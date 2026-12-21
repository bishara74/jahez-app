package com.jahez.api.service;

import com.jahez.api.model.LoyaltyAccount;
import com.jahez.api.model.LoyaltyEntry;
import com.jahez.api.model.Reward;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Duration;
import java.time.Instant;
import java.time.OffsetDateTime;
import java.time.ZoneOffset;
import java.util.List;

/**
 * Loyalty ledger stored in the database: a balance per customer plus every earn and spend.
 * Tiers are based on lifetime points: Green (0), Silver (2,000), Gold (5,000).
 */
@Service
public class LoyaltyService {

    public static final String DEMO_CUSTOMER = "demo";

    private record Tier(String name, int threshold) {}

    private static final List<Tier> TIERS = List.of(
            new Tier("GREEN", 0), new Tier("SILVER", 2000), new Tier("GOLD", 5000));

    private final JdbcClient db;

    public LoyaltyService(JdbcClient db) {
        this.db = db;
    }

    private record Balance(String name, int points, int lifetime) {}

    /** How a new loyalty account starts. */
    public enum Start { EMPTY, WELCOME, DEMO_HISTORY }

    public static final int WELCOME_BONUS = 500;

    /** Creates the customer on first use; the demo customer "Layla" starts with some history. */
    private Balance balanceRow(String customerId) {
        var row = db.sql("select name, points, lifetime from customers where id = ?").param(customerId)
                .query((rs, n) -> new Balance(rs.getString(1), rs.getInt(2), rs.getInt(3))).optional();
        if (row.isPresent()) return row.get();
        boolean demo = DEMO_CUSTOMER.equals(customerId);
        open(customerId, demo ? "Layla" : "Guest", demo ? Start.DEMO_HISTORY : Start.EMPTY);
        return balanceRow(customerId);
    }

    /** Opens the loyalty account for a new user. Demo accounts get a believable history to explore. */
    @Transactional
    public synchronized void open(String customerId, String name, Start start) {
        db.sql("insert into customers (id, name, points, lifetime) values (?, ?, 0, 0)").params(customerId, name)
                .update();
        Instant now = Instant.now();
        switch (start) {
            case EMPTY -> { }
            case WELCOME -> add(customerId, WELCOME_BONUS, "Welcome bonus", "مكافأة ترحيبية", now);
            case DEMO_HISTORY -> {
                add(customerId, 1000, "Welcome bonus", "مكافأة ترحيبية", now.minus(Duration.ofDays(40)));
                add(customerId, 1840, "Family order at Taboon House", "طلب عائلي من بيت الطابون", now.minus(Duration.ofDays(21)));
                add(customerId, -400, "Redeemed: Free Arabic Coffee", "استبدال: قهوة عربية مجانية", now.minus(Duration.ofDays(15)));
                add(customerId, -2000, "Redeemed: Free Main Dish", "استبدال: طبق رئيسي مجاني", now.minus(Duration.ofDays(8)));
                add(customerId, 1260, "Order at Thalj Creamery", "طلب من ثلج", now.minus(Duration.ofDays(3)));
            }
        }
    }

    private void add(String customerId, int pts, String en, String ar, Instant at) {
        add(customerId, pts, Math.max(pts, 0), en, ar, at);
    }

    private void add(String customerId, int pts, int lifetime, String en, String ar, Instant at) {
        db.sql("update customers set points = points + ?, lifetime = lifetime + ? where id = ?")
                .params(pts, lifetime, customerId).update();
        db.sql("insert into loyalty_entries (customer_id, points, reason_en, reason_ar, created_at) values (?, ?, ?, ?, ?)")
                .params(customerId, pts, en, ar, at.atOffset(ZoneOffset.UTC)).update();
    }

    @Transactional
    public synchronized LoyaltyAccount account(String customerId) {
        Balance b = balanceRow(customerId);
        Tier current = TIERS.get(0);
        Tier next = null;
        for (int i = 0; i < TIERS.size(); i++) {
            if (b.lifetime() >= TIERS.get(i).threshold()) {
                current = TIERS.get(i);
                next = i + 1 < TIERS.size() ? TIERS.get(i + 1) : null;
            }
        }
        int toNext = next == null ? 0 : next.threshold() - b.lifetime();
        double progress = next == null ? 1.0
                : (double) (b.lifetime() - current.threshold()) / (next.threshold() - current.threshold());
        List<LoyaltyEntry> history = db.sql("select points, reason_en, reason_ar, created_at from loyalty_entries "
                        + "where customer_id = ? order by created_at desc, id desc limit 50")
                .param(customerId)
                .query((rs, n) -> new LoyaltyEntry(rs.getInt(1), rs.getString(2), rs.getString(3),
                        rs.getObject(4, OffsetDateTime.class).toInstant()))
                .list();
        return new LoyaltyAccount(customerId, b.name(), b.points(), b.lifetime(), current.name(),
                next == null ? null : next.name(), toNext, progress, history);
    }

    @Transactional
    public synchronized int balance(String customerId) {
        return balanceRow(customerId).points();
    }

    @Transactional
    public synchronized void earn(String customerId, int points, String en, String ar) {
        balanceRow(customerId);
        if (points > 0) add(customerId, points, en, ar, Instant.now());
    }

    /** Gives back points spent on an order that fell through. They were earned before, so the tier doesn't move. */
    @Transactional
    public synchronized void refund(String customerId, int points, String en, String ar) {
        balanceRow(customerId);
        if (points > 0) add(customerId, points, 0, en, ar, Instant.now());
    }

    @Transactional
    public synchronized void spend(String customerId, int points, String en, String ar) {
        if (points <= 0) return;
        if (balanceRow(customerId).points() < points) throw new BadRequestException("Not enough points");
        add(customerId, -points, en, ar, Instant.now());
    }

    @Transactional
    public synchronized LoyaltyAccount redeem(String customerId, Reward reward) {
        spend(customerId, reward.cost(), "Redeemed: " + reward.nameEn(), "استبدال: " + reward.nameAr());
        return account(customerId);
    }
}
