package com.jahez.api.auth;

import com.jahez.api.service.NotFoundException;
import org.springframework.security.oauth2.jwt.Jwt;

/** The signed-in user, read from the access token. */
public record CurrentUser(String id, Role role, String name) {

    public static CurrentUser of(Jwt jwt) {
        if (jwt == null) throw AuthException.unauthorized("Sign in to continue.");
        return new CurrentUser(jwt.getSubject(), Role.valueOf(jwt.getClaimAsString("role")),
                jwt.getClaimAsString("name"));
    }

    /** Customers only see their own things; staff, drivers and admins can see any order. */
    public void mustOwn(String customerId, String what) {
        if (role == Role.CUSTOMER && !id.equals(customerId)) {
            // Same answer as a missing order, so ids can't be probed.
            throw new NotFoundException(what + " not found");
        }
    }
}
