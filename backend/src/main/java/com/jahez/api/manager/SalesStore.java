package com.jahez.api.manager;

import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

import java.sql.ResultSet;
import java.sql.SQLException;
import java.time.Duration;
import java.time.Instant;
import java.time.OffsetDateTime;
import java.time.ZoneOffset;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/** Reads real orders for the dashboard. Orders whose card payment never went through are left out. */
@Repository
class SalesStore {

    private static final String COUNTED = " o.created_at >= ? and o.payment_status not in ('PENDING', 'FAILED') ";

    private final JdbcClient db;

    SalesStore(JdbcClient db) {
        this.db = db;
    }

    List<Sale> since(Instant from) {
        OffsetDateTime start = from.atOffset(ZoneOffset.UTC);
        Map<String, List<Sale.Dish>> dishes = new HashMap<>();
        db.sql("select l.* from order_lines l join orders o on o.id = l.order_id where" + COUNTED
                        + "order by l.order_id, l.line_no").param(start)
                .query(rs -> {
                    dishes.computeIfAbsent(rs.getString("order_id"), k -> new ArrayList<>()).add(new Sale.Dish(
                            rs.getString("menu_item_id"), rs.getString("name_en"), rs.getString("name_ar"),
                            rs.getString("emoji"), rs.getInt("quantity"), rs.getBigDecimal("line_total")));
                });
        return db.sql("select o.id, o.branch_id, o.created_at, o.total, o.status, "
                        + "min(case when e.status = 'READY' then e.created_at end) as ready_at, "
                        + "min(case when e.status = 'OUT_FOR_DELIVERY' then e.created_at end) as left_at, "
                        + "min(case when e.status = 'DELIVERED' then e.created_at end) as arrived_at "
                        + "from orders o left join order_events e on e.order_id = o.id where" + COUNTED
                        + "group by o.id, o.branch_id, o.created_at, o.total, o.status").param(start)
                .query((rs, n) -> new Sale(rs.getString("branch_id"), at(rs, "created_at"), rs.getBigDecimal("total"),
                        "CANCELLED".equals(rs.getString("status")),
                        dishes.getOrDefault(rs.getString("id"), List.of()), trip(rs)))
                .list();
    }


    private static Sale.Trip trip(ResultSet rs) throws SQLException {
        Instant placed = at(rs, "created_at"), ready = at(rs, "ready_at"), left = at(rs, "left_at"),
                arrived = at(rs, "arrived_at");
        if (ready == null || left == null || arrived == null) return null;
        return new Sale.Trip(Duration.between(placed, ready).toSeconds(), Duration.between(ready, left).toSeconds(),
                Duration.between(left, arrived).toSeconds());
    }

    private static Instant at(ResultSet rs, String column) throws SQLException {
        OffsetDateTime t = rs.getObject(column, OffsetDateTime.class);
        return t == null ? null : t.toInstant();
    }
}
