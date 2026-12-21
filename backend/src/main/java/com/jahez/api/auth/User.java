package com.jahez.api.auth;

import java.time.Instant;

/** An account. Its id doubles as the customer id for loyalty and orders. */
public record User(String id, String email, String name, String passwordHash, String googleSub, Role role,
                   boolean demo, boolean emailVerified, Instant createdAt) {

    /** What the app is allowed to see about the signed-in user. */
    public record View(String id, String name, String email, Role role, boolean demo, boolean google,
                       boolean hasPassword) {}

    public View view() {
        return new View(id, name, email, role, demo, googleSub != null, passwordHash != null);
    }
}
