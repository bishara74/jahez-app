package com.jahez.api.auth;

/** What a signed-in person may do. Staff run a branch, managers also see its numbers; drivers deliver. */
public enum Role {
    CUSTOMER, DRIVER, STAFF, MANAGER, ADMIN;

    public boolean isStaff() { return this == STAFF || this == MANAGER || this == ADMIN; }
}
