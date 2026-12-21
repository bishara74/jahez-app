package com.jahez.api.auth;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.security.oauth2.core.DelegatingOAuth2TokenValidator;
import org.springframework.security.oauth2.core.OAuth2Error;
import org.springframework.security.oauth2.core.OAuth2TokenValidator;
import org.springframework.security.oauth2.core.OAuth2TokenValidatorResult;
import org.springframework.security.oauth2.jwt.*;
import org.springframework.stereotype.Component;

import java.util.Set;

/**
 * Verifies Google ID tokens against Google's published keys (signature, expiry, issuer, and that the audience is
 * our OAuth client id). Needs GOOGLE_CLIENT_ID; without it Google sign-in is off.
 */
@Component
public class GoogleIdTokenVerifier implements GoogleVerifier {

    private static final Set<String> ISSUERS = Set.of("https://accounts.google.com", "accounts.google.com");

    private final String clientId;
    private volatile JwtDecoder decoder;

    public GoogleIdTokenVerifier(@Value("${jahez.auth.google-client-id:}") String clientId) {
        this.clientId = clientId == null ? "" : clientId.trim();
    }

    @Override
    public boolean enabled() { return !clientId.isEmpty(); }

    @Override
    public String clientId() { return enabled() ? clientId : null; }

    private JwtDecoder decoder() {
        if (decoder == null) {
            NimbusJwtDecoder d = NimbusJwtDecoder.withJwkSetUri("https://www.googleapis.com/oauth2/v3/certs").build();
            OAuth2TokenValidator<Jwt> issuer = jwt -> ISSUERS.contains(String.valueOf(jwt.getClaimAsString("iss")))
                    ? OAuth2TokenValidatorResult.success()
                    : OAuth2TokenValidatorResult.failure(new OAuth2Error("invalid_token", "Wrong issuer", null));
            OAuth2TokenValidator<Jwt> audience = jwt -> jwt.getAudience() != null && jwt.getAudience().contains(clientId)
                    ? OAuth2TokenValidatorResult.success()
                    : OAuth2TokenValidatorResult.failure(new OAuth2Error("invalid_token", "Wrong audience", null));
            d.setJwtValidator(new DelegatingOAuth2TokenValidator<>(JwtValidators.createDefault(), issuer, audience));
            decoder = d;
        }
        return decoder;
    }

    @Override
    public Profile verify(String idToken) {
        if (!enabled()) throw AuthException.unauthorized("Google sign-in isn't set up on this server.");
        try {
            Jwt jwt = decoder().decode(idToken);
            Object verified = jwt.getClaims().get("email_verified");
            return new Profile(jwt.getSubject(), jwt.getClaimAsString("email"),
                    Boolean.TRUE.equals(verified) || "true".equals(String.valueOf(verified)),
                    jwt.getClaimAsString("name"));
        } catch (JwtException e) {
            throw AuthException.unauthorized("Google sign-in failed. Try again.");
        }
    }
}
