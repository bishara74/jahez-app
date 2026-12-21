package com.jahez.api.engage;

import com.jahez.api.model.MenuItem;
import com.jahez.api.model.Order;
import com.jahez.api.model.OrderStatus;
import com.jahez.api.service.BadRequestException;
import com.jahez.api.service.CatalogService;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.Clock;
import java.time.ZoneOffset;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.Map;

/**
 * Customers rate a finished order from 1 to 5 stars; the rating counts for every dish in it.
 * Menu averages blend real ratings with a made-up starting history per dish (like the rest of the demo
 * data), so a new menu doesn't open with empty stars.
 */
@Service
public class RatingService {

    public record ItemRating(double average, int count) {}

    private final JdbcClient db;
    private final CatalogService catalog;
    private final Clock clock = Clock.systemUTC();

    public RatingService(JdbcClient db, CatalogService catalog) {
        this.db = db;
        this.catalog = catalog;
    }

    public void rate(Order o, String customerId, int stars, String comment) {
        if (o.getStatus() != OrderStatus.DELIVERED && o.getStatus() != OrderStatus.PICKED_UP) {
            throw new BadRequestException("You can rate an order once you have it.");
        }
        if (stars < 1 || stars > 5) throw new BadRequestException("Choose 1 to 5 stars.");
        String text = comment == null ? null : comment.strip();
        if (text != null && text.length() > 500) text = text.substring(0, 500);
        try {
            db.sql("insert into ratings (order_id, customer_id, stars, comment, created_at) values (?, ?, ?, ?, ?)")
                    .params(o.getId(), customerId, stars, text == null || text.isEmpty() ? null : text,
                            clock.instant().atOffset(ZoneOffset.UTC))
                    .update();
        } catch (DuplicateKeyException e) {
            throw new BadRequestException("You already rated this order.");
        }
    }

    public Map<String, Integer> starsFor(java.util.Collection<String> orderIds) {
        if (orderIds.isEmpty()) return Map.of();
        Map<String, Integer> out = new HashMap<>();
        db.sql("select order_id, stars from ratings where order_id in (:ids)").param("ids", java.util.List.copyOf(orderIds))
                .query(rs -> { out.put(rs.getString(1), rs.getInt(2)); });
        return out;
    }

    /** Average stars and number of ratings for each dish. */
    public Map<String, ItemRating> items() {
        Map<String, long[]> real = new HashMap<>(); // itemId -> {sum, count}
        db.sql("select l.menu_item_id, r.stars from ratings r join order_lines l on l.order_id = r.order_id")
                .query(rs -> {
                    long[] a = real.computeIfAbsent(rs.getString(1), k -> new long[2]);
                    a[0] += rs.getInt(2);
                    a[1]++;
                });
        Map<String, ItemRating> out = new LinkedHashMap<>();
        for (MenuItem m : catalog.menu(null)) {
            int h = Math.floorMod(m.id().hashCode(), 1000);
            int seedCount = 40 + h % 260;
            double seedAvg = 4.3 + (h % 7) / 10.0 + (m.popular() ? 0.1 : 0);
            long[] r = real.getOrDefault(m.id(), new long[2]);
            double avg = (seedAvg * seedCount + r[0]) / (seedCount + r[1]);
            out.put(m.id(), new ItemRating(BigDecimal.valueOf(Math.min(avg, 5.0)).setScale(1, RoundingMode.HALF_UP)
                    .doubleValue(), (int) (seedCount + r[1])));
        }
        return out;
    }
}
