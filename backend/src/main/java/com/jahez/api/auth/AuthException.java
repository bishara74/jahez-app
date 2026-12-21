package com.jahez.api.auth;

import org.springframework.http.HttpStatus;

/** An auth failure with the HTTP status the client should see. Messages are safe to show to users. */
public class AuthException extends RuntimeException {

    private final HttpStatus status;

    public AuthException(HttpStatus status, String message) {
        super(message);
        this.status = status;
    }

    public HttpStatus status() { return status; }

    public static AuthException unauthorized(String message) { return new AuthException(HttpStatus.UNAUTHORIZED, message); }

    public static AuthException tooMany() {
        return new AuthException(HttpStatus.TOO_MANY_REQUESTS, "Too many attempts. Wait a minute and try again.");
    }
}
