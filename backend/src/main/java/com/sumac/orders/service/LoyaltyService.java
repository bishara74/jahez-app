package com.sumac.orders.service;

import com.sumac.orders.model.LoyaltyAccount;
import com.sumac.orders.model.LoyaltyEntry;
import com.sumac.orders.model.Reward;
import org.springframework.stereotype.Service;

import java.time.Duration;
import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;

/**
 * In-memory loyalty ledger. Tiers are based on lifetime points:
 * Green (0), Silver (2,000), Gold (5,000).
 */
@Service
public class LoyaltyService {

    public static final String DEMO_CUSTOMER = "demo";

    private record Tier(String name, int threshold) {}

    private static final List<Tier> TIERS = List.of(
            new Tier("GREEN", 0), new Tier("SILVER", 2000), new Tier("GOLD", 5000));

    private static final class Ledger {
        final String name;
        int points;
        int lifetime;
        final List<LoyaltyEntry> history = new ArrayList<>();
        Ledger(String name) { this.name = name; }
    }

    private final Map<String, Ledger> ledgers = new ConcurrentHashMap<>();

    public LoyaltyService() {
        Ledger demo = new Ledger("Layla");
        Instant now = Instant.now();
        add(demo, 1000, "Welcome bonus", "مكافأة ترحيبية", now.minus(Duration.ofDays(40)));
        add(demo, 1840, "Family order at Taboon House", "طلب عائلي من بيت الطابون", now.minus(Duration.ofDays(21)));
        add(demo, -400, "Redeemed: Free Arabic Coffee", "استبدال: قهوة عربية مجانية", now.minus(Duration.ofDays(15)));
        add(demo, -2000, "Redeemed: Free Main Dish", "استبدال: طبق رئيسي مجاني", now.minus(Duration.ofDays(8)));
        add(demo, 1260, "Order at Thalj Creamery", "طلب من ثلج", now.minus(Duration.ofDays(3)));
        ledgers.put(DEMO_CUSTOMER, demo);
    }

    private static void add(Ledger l, int pts, String en, String ar, Instant at) {
        l.points += pts;
        if (pts > 0) l.lifetime += pts;
        l.history.add(0, new LoyaltyEntry(pts, en, ar, at));
    }

    private Ledger ledger(String customerId) {
        return ledgers.computeIfAbsent(customerId, id -> new Ledger("Guest"));
    }

    public synchronized LoyaltyAccount account(String customerId) {
        Ledger l = ledger(customerId);
        Tier current = TIERS.get(0);
        Tier next = null;
        for (int i = 0; i < TIERS.size(); i++) {
            if (l.lifetime >= TIERS.get(i).threshold()) {
                current = TIERS.get(i);
                next = i + 1 < TIERS.size() ? TIERS.get(i + 1) : null;
            }
        }
        int toNext = next == null ? 0 : next.threshold() - l.lifetime;
        double progress = next == null ? 1.0
                : (double) (l.lifetime - current.threshold()) / (next.threshold() - current.threshold());
        return new LoyaltyAccount(customerId, l.name, l.points, l.lifetime, current.name(),
                next == null ? null : next.name(), toNext, progress, List.copyOf(l.history));
    }

    public synchronized int balance(String customerId) {
        return ledger(customerId).points;
    }

    public synchronized void earn(String customerId, int points, String en, String ar) {
        if (points > 0) add(ledger(customerId), points, en, ar, Instant.now());
    }

    public synchronized void spend(String customerId, int points, String en, String ar) {
        Ledger l = ledger(customerId);
        if (points <= 0) return;
        if (l.points < points) throw new BadRequestException("Not enough points");
        add(l, -points, en, ar, Instant.now());
    }

    public synchronized LoyaltyAccount redeem(String customerId, Reward reward) {
        spend(customerId, reward.cost(), "Redeemed: " + reward.nameEn(), "استبدال: " + reward.nameAr());
        return account(customerId);
    }
}
