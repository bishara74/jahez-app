package com.jahez.api.auth;

import com.nimbusds.jose.jwk.source.ImmutableSecret;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.security.oauth2.jose.jws.MacAlgorithm;
import org.springframework.security.oauth2.jwt.*;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import javax.crypto.SecretKey;
import javax.crypto.spec.SecretKeySpec;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.security.SecureRandom;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.OffsetDateTime;
import java.util.Base64;
import java.util.HexFormat;
import java.util.UUID;

/**
 * Short-lived signed access tokens (JWT, HS256) and long-lived opaque refresh tokens.
 * Refresh tokens rotate on every use and live in the database only as SHA-256 hashes.
 */
@Service
public class TokenService {

    public static final String ISSUER = "jahez-api";
    private static final Logger log = LoggerFactory.getLogger(TokenService.class);
    private static final SecureRandom RANDOM = new SecureRandom();

    public record Tokens(String accessToken, long expiresIn, String refreshToken, User.View user) {}

    private final JdbcClient db;
    private final JwtEncoder encoder;
    private final JwtDecoder decoder;
    private final Duration accessTtl;
    private final Duration refreshTtl;
    private final Clock clock = Clock.systemUTC();

    public TokenService(JdbcClient db,
                        @Value("${jahez.auth.jwt-secret:}") String secret,
                        @Value("${jahez.auth.access-minutes:15}") long accessMinutes,
                        @Value("${jahez.auth.refresh-days:30}") long refreshDays) {
        this.db = db;
        SecretKey key = key(secret);
        this.encoder = new NimbusJwtEncoder(new ImmutableSecret<>(key));
        NimbusJwtDecoder d = NimbusJwtDecoder.withSecretKey(key).macAlgorithm(MacAlgorithm.HS256).build();
        d.setJwtValidator(JwtValidators.createDefaultWithIssuer(ISSUER));
        this.decoder = d;
        this.accessTtl = Duration.ofMinutes(accessMinutes);
        this.refreshTtl = Duration.ofDays(refreshDays);
    }

    /** Any JWT_SECRET string works: it is hashed to a 256-bit key. Without one, a random key lasts until restart. */
    private static SecretKey key(String secret) {
        byte[] bytes;
        if (secret == null || secret.isBlank()) {
            log.warn("JWT_SECRET is not set; using a random key, so sign-ins end when the server restarts");
            bytes = new byte[32];
            RANDOM.nextBytes(bytes);
        } else {
            bytes = sha256(secret.getBytes(StandardCharsets.UTF_8));
        }
        return new SecretKeySpec(bytes, "HmacSHA256");
    }

    public JwtDecoder decoder() { return decoder; }

    @Transactional
    public Tokens issue(User user) {
        return issue(user, UUID.randomUUID().toString());
    }

    private Tokens issue(User user, String family) {
        Instant now = clock.instant();
        JwtClaimsSet claims = JwtClaimsSet.builder()
                .issuer(ISSUER)
                .subject(user.id())
                .issuedAt(now)
                .expiresAt(now.plus(accessTtl))
                .claim("role", user.role().name())
                .claim("name", user.name())
                .build();
        String access = encoder.encode(JwtEncoderParameters.from(
                JwsHeader.with(MacAlgorithm.HS256).build(), claims)).getTokenValue();
        String refresh = randomToken();
        db.sql("insert into refresh_tokens (token_hash, user_id, family, created_at, expires_at) values (?, ?, ?, ?, ?)")
                .params(hash(refresh), user.id(), family, UserStore.utc(now), UserStore.utc(now.plus(refreshTtl)))
                .update();
        return new Tokens(access, accessTtl.toSeconds(), refresh, user.view());
    }

    private record Stored(String userId, String family, Instant expiresAt, Instant revokedAt) {}

    /**
     * Swaps a refresh token for a new pair. A token that was already used means it leaked (or two tabs raced),
     * so the whole family is revoked and the user signs in again.
     * The revocation must survive the error, hence noRollbackFor.
     */
    @Transactional(noRollbackFor = AuthException.class)
    public Tokens rotate(String refreshToken, UserStore users) {
        if (refreshToken == null || refreshToken.isBlank()) throw AuthException.unauthorized("Sign in again.");
        String h = hash(refreshToken);
        Stored s = db.sql("select user_id, family, expires_at, revoked_at from refresh_tokens where token_hash = ?")
                .param(h)
                .query((rs, n) -> new Stored(rs.getString(1), rs.getString(2),
                        rs.getObject(3, OffsetDateTime.class).toInstant(),
                        rs.getObject(4, OffsetDateTime.class) == null ? null
                                : rs.getObject(4, OffsetDateTime.class).toInstant()))
                .optional().orElseThrow(() -> AuthException.unauthorized("Sign in again."));
        Instant now = clock.instant();
        if (s.revokedAt() != null) {
            revokeFamily(s.family());
            throw AuthException.unauthorized("This session was ended. Sign in again.");
        }
        if (s.expiresAt().isBefore(now)) throw AuthException.unauthorized("Your session expired. Sign in again.");
        db.sql("update refresh_tokens set revoked_at = ? where token_hash = ?").params(UserStore.utc(now), h).update();
        User user = users.byId(s.userId()).orElseThrow(() -> AuthException.unauthorized("Sign in again."));
        return issue(user, s.family());
    }

    /** Signs out one device. */
    public void revoke(String refreshToken) {
        if (refreshToken == null) return;
        db.sql("select family from refresh_tokens where token_hash = ?").param(hash(refreshToken))
                .query(String.class).optional().ifPresent(this::revokeFamily);
    }

    /** Signs out every device. Access tokens already handed out still work until they expire (15 minutes). */
    public int revokeAll(String userId) {
        return db.sql("update refresh_tokens set revoked_at = ? where user_id = ? and revoked_at is null")
                .params(UserStore.utc(clock.instant()), userId).update();
    }

    private void revokeFamily(String family) {
        db.sql("update refresh_tokens set revoked_at = ? where family = ? and revoked_at is null")
                .params(UserStore.utc(clock.instant()), family).update();
    }

    public static String randomToken() {
        byte[] b = new byte[32];
        RANDOM.nextBytes(b);
        return Base64.getUrlEncoder().withoutPadding().encodeToString(b);
    }

    public static String hash(String token) {
        return HexFormat.of().formatHex(sha256(token.getBytes(StandardCharsets.UTF_8)));
    }

    private static byte[] sha256(byte[] in) {
        try {
            return MessageDigest.getInstance("SHA-256").digest(in);
        } catch (NoSuchAlgorithmException e) {
            throw new AuthException(HttpStatus.INTERNAL_SERVER_ERROR, "SHA-256 missing");
        }
    }
}
