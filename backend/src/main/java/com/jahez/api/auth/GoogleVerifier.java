package com.jahez.api.auth;

/** Checks a Google ID token from Google Identity Services and returns who it belongs to. */
public interface GoogleVerifier {

    record Profile(String sub, String email, boolean emailVerified, String name) {}

    boolean enabled();

    String clientId();

    Profile verify(String idToken);
}
