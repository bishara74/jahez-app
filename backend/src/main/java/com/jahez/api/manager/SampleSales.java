package com.jahez.api.manager;

import com.jahez.api.model.Branch;
import com.jahez.api.model.MenuItem;
import com.jahez.api.service.CatalogService;
import com.jahez.api.service.OrderService;
import org.springframework.stereotype.Component;

import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Random;

/**
 * Made-up trading history, so a demo manager opens a dashboard with something in it. It is computed, never stored,
 * and every day comes out the same each time it is asked for. The app labels it as sample data.
 */
@Component
class SampleSales {

    /** Orders on an ordinary day, and minutes a typical drive takes. */
    private record Profile(int orders, int drive) {}

    private static final Map<String, Profile> BRANCHES = Map.of(
            "rmh-center", new Profile(30, 16),
            "bjl-old", new Profile(22, 9),
            "bth-old", new Profile(16, 11),
            "nbl-rafidia", new Profile(12, 13));
    /** Monday to Sunday: the weekend starts on Thursday evening. */
    private static final double[] WEEKDAY = {0.85, 0.85, 0.95, 1.3, 1.45, 1.1, 0.9};
    private static final int OPENS = 10;
    /** How busy each hour is from opening: a lunch peak and a bigger evening one. */
    private static final double[] HOURS = {3, 4, 7, 11, 10, 6, 4, 5, 9, 13, 12, 8};

    private final CatalogService catalog;

    SampleSales(CatalogService catalog) {
        this.catalog = catalog;
    }

    List<Sale> between(LocalDate first, Instant now, ZoneId zone) {
        List<MenuItem> menu = catalog.menu(null);
        double[] appeal = menu.stream()
                .mapToDouble(m -> (m.popular() ? 2.4 : 1) * (0.6 + Math.floorMod(m.id().hashCode(), 97) / 97.0))
                .toArray();
        List<Sale> sales = new ArrayList<>();
        for (LocalDate day = first; !day.isAfter(now.atZone(zone).toLocalDate()); day = day.plusDays(1)) {
            for (Branch branch : catalog.branches()) {
                Profile p = BRANCHES.getOrDefault(branch.id(), new Profile(12, 12));
                Random r = new Random(day.toEpochDay() * 1_000_003 + branch.id().hashCode());
                double season = 1 + 0.12 * Math.sin(day.toEpochDay() / 19.0);
                long orders = Math.round(p.orders() * WEEKDAY[day.getDayOfWeek().getValue() - 1] * season
                        * (0.85 + 0.3 * r.nextDouble()));
                for (int i = 0; i < orders; i++) {
                    Sale s = order(branch.id(), p, day, zone, menu, appeal, now, r);
                    if (!s.placedAt().isAfter(now)) sales.add(s);
                }
            }
        }
        return sales;
    }

    private static Sale order(String branch, Profile p, LocalDate day, ZoneId zone, List<MenuItem> menu,
                              double[] appeal, Instant now, Random r) {
        int slot = pick(HOURS, r);
        Instant placed = day.atTime(OPENS + slot, r.nextInt(60), r.nextInt(60)).atZone(zone).toInstant();
        Map<String, Sale.Dish> dishes = new LinkedHashMap<>();
        BigDecimal total = BigDecimal.ZERO;
        int lines = 1 + (r.nextDouble() < 0.65 ? 1 : 0) + (r.nextDouble() < 0.3 ? 1 : 0);
        for (int i = 0; i < lines; i++) {
            MenuItem m = menu.get(pick(appeal, r));
            int quantity = r.nextDouble() < 0.28 ? 2 : 1;
            BigDecimal amount = m.price().multiply(BigDecimal.valueOf(quantity));
            if (dishes.putIfAbsent(m.id(), new Sale.Dish(m.id(), m.nameEn(), m.nameAr(), m.emoji(), quantity, amount))
                    == null) total = total.add(amount);
        }
        boolean delivery = r.nextDouble() < 0.45;
        if (delivery) total = total.add(OrderService.DELIVERY_FEE);
        boolean cancelled = r.nextDouble() < 0.03;
        boolean busy = HOURS[slot] >= 10;
        Sale.Trip trip = new Sale.Trip(seconds(busy ? 15 : 11, 4, r), seconds(busy ? 6 : 3, 2, r),
                seconds(p.drive(), 4, r));
        boolean arrived = delivery && !cancelled && !placed.plusSeconds(trip.total()).isAfter(now);
        return new Sale(branch, placed, total, cancelled, List.copyOf(dishes.values()), arrived ? trip : null);
    }

    private static long seconds(int minutes, int spread, Random r) {
        return Math.max(60, Math.round((minutes + r.nextGaussian() * spread) * 60));
    }


    private static int pick(double[] weights, Random r) {
        double sum = 0;
        for (double w : weights) sum += w;
        double at = r.nextDouble() * sum;
        for (int i = 0; i < weights.length; i++) {
            at -= weights[i];
            if (at < 0) return i;
        }
        return weights.length - 1;
    }
}
