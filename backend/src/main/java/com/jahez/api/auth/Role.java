package com.jahez.api.auth;

/** What a signed-in person may do. Staff and admins run branches; drivers deliver. */
public enum Role {
    CUSTOMER, DRIVER, STAFF, ADMIN;

    public boolean isStaff() { return this == STAFF || this == ADMIN; }
}
