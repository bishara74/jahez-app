package com.jahez.api.auth;

import org.springframework.jdbc.core.RowMapper;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

import java.time.Instant;
import java.time.OffsetDateTime;
import java.time.ZoneOffset;
import java.util.Optional;

@Repository
public class UserStore {

    private static final String COLUMNS =
            "id, email, name, password_hash, google_sub, role, demo, email_verified, created_at";

    private static final RowMapper<User> ROW = (rs, n) -> new User(
            rs.getString("id"), rs.getString("email"), rs.getString("name"), rs.getString("password_hash"),
            rs.getString("google_sub"), Role.valueOf(rs.getString("role")), rs.getBoolean("demo"),
            rs.getBoolean("email_verified"), rs.getObject("created_at", OffsetDateTime.class).toInstant());

    private final JdbcClient db;

    public UserStore(JdbcClient db) {
        this.db = db;
    }

    public void insert(User u) {
        db.sql("insert into users (" + COLUMNS + ") values (?, ?, ?, ?, ?, ?, ?, ?, ?)")
                .params(u.id(), u.email(), u.name(), u.passwordHash(), u.googleSub(), u.role().name(), u.demo(),
                        u.emailVerified(), u.createdAt().atOffset(ZoneOffset.UTC))
                .update();
    }

    public Optional<User> byId(String id) {
        return db.sql("select " + COLUMNS + " from users where id = ?").param(id).query(ROW).optional();
    }

    public Optional<User> byEmail(String email) {
        return db.sql("select " + COLUMNS + " from users where email = ?").param(email).query(ROW).optional();
    }

    public Optional<User> byGoogleSub(String sub) {
        return db.sql("select " + COLUMNS + " from users where google_sub = ?").param(sub).query(ROW).optional();
    }

    public void linkGoogle(String id, String sub) {
        db.sql("update users set google_sub = ?, email_verified = true where id = ?").params(sub, id).update();
    }

    public void rename(String id, String name) {
        db.sql("update users set name = ? where id = ?").params(name, id).update();
        db.sql("update customers set name = ? where id = ?").params(name, id).update();
    }

    public void setPassword(String id, String hash) {
        db.sql("update users set password_hash = ? where id = ?").params(hash, id).update();
    }

    public void verifyEmail(String id) {
        db.sql("update users set email_verified = true where id = ?").param(id).update();
    }

    public int count() {
        return db.sql("select count(*) from users").query(Integer.class).single();
    }

    static OffsetDateTime utc(Instant t) { return t.atOffset(ZoneOffset.UTC); }
}
