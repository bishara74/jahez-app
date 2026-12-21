package com.jahez.api.data;

import com.jahez.api.model.*;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;
import org.springframework.transaction.annotation.Transactional;

import java.sql.ResultSet;
import java.sql.SQLException;
import java.time.Instant;
import java.time.OffsetDateTime;
import java.time.ZoneOffset;
import java.util.*;

/** Orders, their lines and status events, in plain SQL over JdbcClient. */
@Repository
public class OrderStore {

    private static final String COLUMNS = "id, customer_id, branch_id, fulfillment, address_id, subtotal, discount, "
            + "delivery_fee, total, points_redeemed, points_earned, created_at, delivery_started_at";

    private final JdbcClient db;

    public OrderStore(JdbcClient db) {
        this.db = db;
    }

    static OffsetDateTime ts(Instant i) {
        return i == null ? null : i.atOffset(ZoneOffset.UTC);
    }

    static Instant instant(ResultSet rs, String col) throws SQLException {
        OffsetDateTime t = rs.getObject(col, OffsetDateTime.class);
        return t == null ? null : t.toInstant();
    }

    /** The next order number, J-1041 upwards. */
    public int nextSeq() {
        Integer max = db.sql("select max(seq) from orders").query(Integer.class).optional().orElse(null);
        return (max == null ? 1040 : max) + 1;
    }

    @Transactional
    public void insert(Order o, int seq) {
        db.sql("insert into orders (" + COLUMNS + ", seq, status) values "
                        + "(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)")
                .params(o.getId(), o.getCustomerId(), o.getBranchId(), o.getFulfillment().name(), o.getAddressId(),
                        o.getSubtotal(), o.getDiscount(), o.getDeliveryFee(), o.getTotal(), o.getPointsRedeemed(),
                        o.getPointsEarned(), ts(o.getCreatedAt()), ts(o.getDeliveryStartedAt()), seq,
                        o.getStatus().name())
                .update();
        List<OrderLine> lines = o.getLines();
        for (int i = 0; i < lines.size(); i++) {
            OrderLine l = lines.get(i);
            db.sql("insert into order_lines values (?, ?, ?, ?, ?, ?, ?, ?, ?)")
                    .params(o.getId(), i, l.menuItemId(), l.nameEn(), l.nameAr(), l.emoji(), l.quantity(),
                            l.unitPrice(), l.lineTotal())
                    .update();
        }
        List<StatusChange> history = o.getHistory();
        for (int i = 0; i < history.size(); i++) insertEvent(o.getId(), i, history.get(i));
    }

    /** Saves a status change: the new status on the order row and the newest history event. */
    @Transactional
    public void saveStatus(Order o) {
        db.sql("update orders set status = ?, delivery_started_at = ? where id = ?")
                .params(o.getStatus().name(), ts(o.getDeliveryStartedAt()), o.getId())
                .update();
        List<StatusChange> history = o.getHistory();
        insertEvent(o.getId(), history.size() - 1, history.get(history.size() - 1));
    }

    private void insertEvent(String orderId, int seq, StatusChange c) {
        db.sql("insert into order_events values (?, ?, ?, ?)")
                .params(orderId, seq, c.status().name(), ts(c.at()))
                .update();
    }

    public Optional<Order> find(String id) {
        return load("select " + COLUMNS + " from orders where id = ?", id).stream().findFirst();
    }

    public List<Order> forCustomer(String customerId) {
        return load("select " + COLUMNS + " from orders where customer_id = ? order by seq desc", customerId);
    }

    /** Orders the simulator still has to move along. */
    public List<Order> active() {
        return load("select " + COLUMNS + " from orders where status in ('PLACED', 'PREPARING', 'OUT_FOR_DELIVERY')");
    }

    private record Row(String id, String customerId, String branchId, Fulfillment fulfillment, String addressId,
                       java.math.BigDecimal subtotal, java.math.BigDecimal discount, java.math.BigDecimal fee,
                       java.math.BigDecimal total, int redeemed, int earned, Instant createdAt, Instant started) {}

    private List<Order> load(String sql, Object... params) {
        List<Row> rows = db.sql(sql).params(params).query((rs, n) -> new Row(
                rs.getString("id"), rs.getString("customer_id"), rs.getString("branch_id"),
                Fulfillment.valueOf(rs.getString("fulfillment")), rs.getString("address_id"),
                rs.getBigDecimal("subtotal"), rs.getBigDecimal("discount"), rs.getBigDecimal("delivery_fee"),
                rs.getBigDecimal("total"), rs.getInt("points_redeemed"), rs.getInt("points_earned"),
                instant(rs, "created_at"), instant(rs, "delivery_started_at"))).list();
        if (rows.isEmpty()) return List.of();

        List<String> ids = rows.stream().map(Row::id).toList();
        Map<String, List<OrderLine>> lines = new HashMap<>();
        db.sql("select * from order_lines where order_id in (:ids) order by order_id, line_no")
                .param("ids", ids)
                .query(rs -> {
                    lines.computeIfAbsent(rs.getString("order_id"), k -> new ArrayList<>()).add(new OrderLine(
                            rs.getString("menu_item_id"), rs.getString("name_en"), rs.getString("name_ar"),
                            rs.getString("emoji"), rs.getInt("quantity"), rs.getBigDecimal("unit_price"),
                            rs.getBigDecimal("line_total")));
                });
        Map<String, List<StatusChange>> events = new HashMap<>();
        db.sql("select * from order_events where order_id in (:ids) order by order_id, seq")
                .param("ids", ids)
                .query(rs -> {
                    events.computeIfAbsent(rs.getString("order_id"), k -> new ArrayList<>()).add(new StatusChange(
                            OrderStatus.valueOf(rs.getString("status")), instant(rs, "created_at")));
                });
        return rows.stream().map(r -> new Order(r.id(), r.customerId(), r.branchId(), r.fulfillment(), r.addressId(),
                lines.getOrDefault(r.id(), List.of()), r.subtotal(), r.discount(), r.fee(), r.total(), r.redeemed(),
                r.earned(), r.createdAt(), events.getOrDefault(r.id(), List.of()), r.started())).toList();
    }
}
