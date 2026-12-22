package com.jahez.api.auth;

import com.jahez.api.engage.NotificationService;
import com.jahez.api.service.LoyaltyService;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.nio.charset.StandardCharsets;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.OffsetDateTime;
import java.util.Locale;
import java.util.UUID;
import java.util.regex.Pattern;

@Service
public class AuthService {

    private static final Pattern EMAIL = Pattern.compile("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$");
    private static final Duration RESET_TTL = Duration.ofMinutes(30);
    /** Compared against when the email is unknown, so a wrong email takes as long as a wrong password. */
    private final String dummyHash;

    private final UserStore users;
    private final TokenService tokens;
    private final PasswordEncoder passwords;
    private final GoogleVerifier google;
    private final LoyaltyService loyalty;
    private final Mailer mailer;
    private final JdbcClient db;
    private final NotificationService notifications;
    private final String appUrl;
    private final Clock clock = Clock.systemUTC();

    public AuthService(UserStore users, TokenService tokens, PasswordEncoder passwords, GoogleVerifier google,
                       LoyaltyService loyalty, Mailer mailer, JdbcClient db, NotificationService notifications,
                       @Value("${jahez.app-url:http://localhost:5000}") String appUrl) {
        this.users = users;
        this.tokens = tokens;
        this.passwords = passwords;
        this.google = google;
        this.loyalty = loyalty;
        this.mailer = mailer;
        this.db = db;
        this.notifications = notifications;
        this.appUrl = appUrl.replaceAll("/+$", "");
        this.dummyHash = passwords.encode(UUID.randomUUID().toString());
    }

    private void welcome(String id, String name) {
        try {
            notifications.welcome(id, name);
        } catch (RuntimeException ignored) {
            // a missing welcome note must never block sign-up
        }
    }

    static String normalizeEmail(String email) {
        return email == null ? "" : email.trim().toLowerCase(Locale.ROOT);
    }

    static void checkPassword(String password) {
        if (password == null || password.length() < 8) throw bad("Use at least 8 characters for your password.");
        // BCrypt reads at most 72 bytes.
        if (password.getBytes(StandardCharsets.UTF_8).length > 72) throw bad("That password is too long.");
    }

    private static AuthException bad(String message) { return new AuthException(HttpStatus.BAD_REQUEST, message); }

    private static String cleanName(String name) {
        String n = name == null ? "" : name.trim().replaceAll("\\s+", " ");
        if (n.isEmpty()) throw bad("Tell us your name.");
        return n.length() > 60 ? n.substring(0, 60) : n;
    }

    @Transactional
    public TokenService.Tokens register(String name, String email, String password) {
        String e = normalizeEmail(email);
        if (e.length() > 254 || !EMAIL.matcher(e).matches()) throw bad("That email doesn't look right.");
        checkPassword(password);
        if (users.byEmail(e).isPresent()) {
            throw new AuthException(HttpStatus.CONFLICT, "An account with this email already exists. Sign in instead.");
        }
        User u = new User(newId(), e, cleanName(name), passwords.encode(password), null, Role.CUSTOMER, false, false,
                clock.instant());
        users.insert(u);
        loyalty.open(u.id(), u.name(), LoyaltyService.Start.WELCOME);
        welcome(u.id(), u.name());
        return tokens.issue(u);
    }

    public TokenService.Tokens login(String email, String password) {
        var user = users.byEmail(normalizeEmail(email));
        String hash = user.map(User::passwordHash).orElse(null);
        boolean ok = passwords.matches(password == null ? "" : password, hash == null ? dummyHash : hash);
        if (user.isEmpty() || hash == null || !ok) {
            if (user.isPresent() && hash == null && user.get().googleSub() != null) {
                throw AuthException.unauthorized("This account uses Google. Continue with Google instead.");
            }
            throw AuthException.unauthorized("Wrong email or password.");
        }
        return tokens.issue(user.get());
    }

    /**
     * Signs in with Google: a known Google account signs in, a verified email that already has a password
     * account gets Google linked to it, and anyone else gets a new account. If that account never proved it owns
     * the email, its password and sessions end: someone else may have signed up with the address first.
     */
    @Transactional
    public TokenService.Tokens google(String idToken) {
        GoogleVerifier.Profile p = google.verify(idToken);
        var bySub = users.byGoogleSub(p.sub());
        if (bySub.isPresent()) return tokens.issue(bySub.get());
        String email = normalizeEmail(p.email());
        if (!email.isEmpty() && p.emailVerified()) {
            var byEmail = users.byEmail(email);
            if (byEmail.isPresent()) {
                if (!byEmail.get().emailVerified()) {
                    users.setPassword(byEmail.get().id(), null);
                    tokens.revokeAll(byEmail.get().id());
                }
                users.linkGoogle(byEmail.get().id(), p.sub());
                return tokens.issue(users.byId(byEmail.get().id()).orElseThrow());
            }
        }
        String name = p.name() == null || p.name().isBlank() ? email.split("@")[0] : p.name();
        User u = new User(newId(), email.isEmpty() || !p.emailVerified() ? null : email, cleanName(name), null,
                p.sub(), Role.CUSTOMER, false, p.emailVerified(), clock.instant());
        users.insert(u);
        loyalty.open(u.id(), u.name(), LoyaltyService.Start.WELCOME);
        welcome(u.id(), u.name());
        return tokens.issue(u);
    }

    /** One tap demo accounts for people trying the app, one fresh account per tap. */
    @Transactional
    public TokenService.Tokens demo(Role role) {
        Role r = role == null ? Role.CUSTOMER : role;
        if (r == Role.ADMIN) throw bad("There is no demo admin.");
        String name = switch (r) {
            case CUSTOMER -> "Layla";
            case STAFF -> "Nadia";
            case MANAGER -> "Rana";
            case DRIVER -> "Omar";
            case ADMIN -> throw bad("There is no demo admin.");
        };
        User u = new User("demo-" + UUID.randomUUID(), null, name, null, null, r, true, false, clock.instant());
        users.insert(u);
        loyalty.open(u.id(), name, r == Role.CUSTOMER ? LoyaltyService.Start.DEMO_HISTORY : LoyaltyService.Start.EMPTY);
        if (r == Role.CUSTOMER) welcome(u.id(), name);
        return tokens.issue(u);
    }

    public TokenService.Tokens refresh(String refreshToken) {
        return tokens.rotate(refreshToken, users);
    }

    public void logout(String refreshToken) {
        tokens.revoke(refreshToken);
    }

    public int logoutEverywhere(String userId) {
        return tokens.revokeAll(userId);
    }

    public User.View me(String userId) {
        return user(userId).view();
    }

    public User user(String userId) {
        return users.byId(userId).orElseThrow(() -> AuthException.unauthorized("Sign in again."));
    }

    public User.View rename(String userId, String name) {
        users.rename(userId, cleanName(name));
        return me(userId);
    }

    /** Sets or changes the password; the current one is required if there is one. Ends other sessions. */
    @Transactional
    public User.View changePassword(String userId, String current, String next) {
        User u = user(userId);
        if (u.demo()) throw bad("Demo accounts can't set a password. Create your own account instead.");
        if (u.passwordHash() != null && !passwords.matches(current == null ? "" : current, u.passwordHash())) {
            throw AuthException.unauthorized("Your current password is wrong.");
        }
        checkPassword(next);
        users.setPassword(userId, passwords.encode(next));
        tokens.revokeAll(userId);
        return me(userId);
    }

    /** Emails a reset link if the account exists. The answer is the same either way. */
    public void forgotPassword(String email) {
        users.byEmail(normalizeEmail(email)).filter(u -> !u.demo()).ifPresent(u -> {
            String token = TokenService.randomToken();
            db.sql("insert into password_resets (token_hash, user_id, expires_at) values (?, ?, ?)")
                    .params(TokenService.hash(token), u.id(), UserStore.utc(clock.instant().plus(RESET_TTL)))
                    .update();
            mailer.passwordReset(u.email(), u.name(), appUrl + "/?reset=" + token);
        });
    }

    private record Reset(String userId, Instant expiresAt, boolean used) {}

    @Transactional
    public TokenService.Tokens resetPassword(String token, String password) {
        checkPassword(password);
        String h = TokenService.hash(token == null ? "" : token);
        Reset r = db.sql("select user_id, expires_at, used_at from password_resets where token_hash = ?").param(h)
                .query((rs, n) -> new Reset(rs.getString(1), rs.getObject(2, OffsetDateTime.class).toInstant(),
                        rs.getObject(3) != null))
                .optional()
                .filter(x -> !x.used() && x.expiresAt().isAfter(clock.instant()))
                .orElseThrow(() -> bad("This reset link has expired or was already used. Ask for a new one."));
        db.sql("update password_resets set used_at = ? where token_hash = ?").params(UserStore.utc(clock.instant()), h)
                .update();
        users.setPassword(r.userId(), passwords.encode(password));
        users.verifyEmail(r.userId()); // the link only went to that inbox
        tokens.revokeAll(r.userId());
        return tokens.issue(user(r.userId()));
    }

    private static String newId() {
        return "u-" + UUID.randomUUID();
    }
}
