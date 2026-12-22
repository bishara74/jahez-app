package com.jahez.api.auth;

import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.*;

import java.time.Duration;
import java.util.Map;

@Tag(name = "Accounts")
@RestController
@RequestMapping("/api")
public class AuthController {

    public record RegisterRequest(String name, String email, String password) {}
    public record LoginRequest(String email, String password) {}
    public record GoogleRequest(String idToken) {}
    public record DemoRequest(Role role) {}
    public record RefreshRequest(String refreshToken) {}
    public record ForgotRequest(String email) {}
    public record ResetRequest(String token, String password) {}
    public record ProfileRequest(String name) {}
    public record PasswordRequest(String currentPassword, String newPassword) {}
    public record Config(String googleClientId, boolean resetEmails) {}

    private static final Duration MINUTE = Duration.ofMinutes(1);
    private static final Duration QUARTER = Duration.ofMinutes(15);

    private final AuthService auth;
    private final RateLimiter limits;
    private final GoogleVerifier google;
    private final Mailer mailer;

    public AuthController(AuthService auth, RateLimiter limits, GoogleVerifier google, Mailer mailer) {
        this.auth = auth;
        this.limits = limits;
        this.google = google;
        this.mailer = mailer;
    }

    /**
     * The caller's address, for rate limits. Render sits behind Cloudflare, which sets CF-Connecting-IP itself;
     * X-Forwarded-For keeps whatever the caller sent in front, so it is only the fallback.
     */
    static String ip(HttpServletRequest req) {
        String cf = req.getHeader("CF-Connecting-IP");
        if (cf != null && !cf.isBlank()) return cf.trim();
        String f = req.getHeader("X-Forwarded-For");
        return f == null || f.isBlank() ? req.getRemoteAddr() : f.split(",")[0].trim();
    }

    @Operation(summary = "What sign-in options this server offers")
    @GetMapping("/auth/config")
    public Config config() {
        return new Config(google.clientId(), mailer.enabled());
    }

    @Operation(summary = "Create an account with email and password")
    @PostMapping("/auth/register")
    @ResponseStatus(HttpStatus.CREATED)
    public TokenService.Tokens register(@RequestBody RegisterRequest r, HttpServletRequest req) {
        limits.hit("register:" + ip(req), 5, QUARTER);
        return auth.register(r.name(), r.email(), r.password());
    }

    @Operation(summary = "Sign in with email and password")
    @PostMapping("/auth/login")
    public TokenService.Tokens login(@RequestBody LoginRequest r, HttpServletRequest req) {
        String email = AuthService.normalizeEmail(r.email());
        limits.hit("login-ip:" + ip(req), 20, MINUTE);
        limits.hit("login:" + email, 8, QUARTER);
        TokenService.Tokens t = auth.login(email, r.password());
        limits.clear("login:" + email);
        return t;
    }

    @Operation(summary = "Sign in or sign up with a Google ID token")
    @PostMapping("/auth/google")
    public TokenService.Tokens google(@RequestBody GoogleRequest r, HttpServletRequest req) {
        limits.hit("google:" + ip(req), 20, MINUTE);
        return auth.google(r.idToken());
    }

    @Operation(summary = "Start a fresh demo account: CUSTOMER (default), STAFF, MANAGER or DRIVER")
    @PostMapping("/auth/demo")
    public TokenService.Tokens demo(@RequestBody(required = false) DemoRequest r, HttpServletRequest req) {
        limits.hit("demo:" + ip(req), 15, QUARTER);
        return auth.demo(r == null ? null : r.role());
    }

    @Operation(summary = "Swap a refresh token for a new access and refresh token")
    @PostMapping("/auth/refresh")
    public TokenService.Tokens refresh(@RequestBody RefreshRequest r) {
        return auth.refresh(r.refreshToken());
    }

    @Operation(summary = "Sign out this device")
    @PostMapping("/auth/logout")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void logout(@RequestBody RefreshRequest r) {
        auth.logout(r.refreshToken());
    }

    @Operation(summary = "Sign out every device")
    @PostMapping("/auth/logout-all")
    public Map<String, Integer> logoutAll(@AuthenticationPrincipal Jwt jwt) {
        return Map.of("sessionsEnded", auth.logoutEverywhere(CurrentUser.of(jwt).id()));
    }

    @Operation(summary = "Email a password reset link (same answer whether or not the email exists)")
    @PostMapping("/auth/forgot")
    @ResponseStatus(HttpStatus.ACCEPTED)
    public void forgot(@RequestBody ForgotRequest r, HttpServletRequest req) {
        limits.hit("forgot-ip:" + ip(req), 5, QUARTER);
        limits.hit("forgot:" + AuthService.normalizeEmail(r.email()), 3, QUARTER);
        auth.forgotPassword(r.email());
    }

    @Operation(summary = "Choose a new password with the token from the email")
    @PostMapping("/auth/reset")
    public TokenService.Tokens reset(@RequestBody ResetRequest r, HttpServletRequest req) {
        limits.hit("reset:" + ip(req), 10, QUARTER);
        return auth.resetPassword(r.token(), r.password());
    }

    @Operation(summary = "The signed-in user")
    @GetMapping("/me")
    public User.View me(@AuthenticationPrincipal Jwt jwt) {
        return auth.me(CurrentUser.of(jwt).id());
    }

    @Operation(summary = "Change your name")
    @PatchMapping("/me")
    public User.View update(@AuthenticationPrincipal Jwt jwt, @RequestBody ProfileRequest r) {
        return auth.rename(CurrentUser.of(jwt).id(), r.name());
    }

    @Operation(summary = "Set or change your password (signs out your other devices)")
    @PostMapping("/me/password")
    public User.View password(@AuthenticationPrincipal Jwt jwt, @RequestBody PasswordRequest r) {
        return auth.changePassword(CurrentUser.of(jwt).id(), r.currentPassword(), r.newPassword());
    }
}
