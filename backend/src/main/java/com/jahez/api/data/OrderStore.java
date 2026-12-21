package com.jahez.api.data;

import com.jahez.api.model.*;
import com.jahez.api.payments.PaymentMethod;
import com.jahez.api.payments.PaymentStatus;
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
            + "delivery_fee, total, points_redeemed, points_earned, created_at, delivery_started_at, kitchen_manual, "
            + "driver_user_id, driver_name, payment_method, payment_status, payment_ref, card_brand, card_last4, promo_code, promo_discount";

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
                        + "(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)")
                .params(o.getId(), o.getCustomerId(), o.getBranchId(), o.getFulfillment().name(), o.getAddressId(),
                        o.getSubtotal(), o.getDiscount(), o.getDeliveryFee(), o.getTotal(), o.getPointsRedeemed(),
                        o.getPointsEarned(), ts(o.getCreatedAt()), ts(o.getDeliveryStartedAt()), o.isKitchenManual(),
                        o.getDriverUserId(), o.getDriverName(), o.getPaymentMethod().name(),
                        o.getPaymentStatus().name(), o.getPaymentRef(), o.getCardBrand(), o.getCardLast4(),
                        o.getPromoCode(), o.getPromoDiscount(), seq,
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
        db.sql("update orders set status = ?, delivery_started_at = ?, kitchen_manual = ?, driver_user_id = ?, "
                        + "driver_name = ? where id = ?")
                .params(o.getStatus().name(), ts(o.getDeliveryStartedAt()), o.isKitchenManual(), o.getDriverUserId(),
                        o.getDriverName(), o.getId())
                .update();
        savePayment(o);
        List<StatusChange> history = o.getHistory();
        insertEvent(o.getId(), history.size() - 1, history.get(history.size() - 1));
    }

    /** Saves only the payment fields (a payment can settle without the status changing). */
    public void savePayment(Order o) {
        db.sql("update orders set payment_method = ?, payment_status = ?, payment_ref = ?, card_brand = ?, "
                        + "card_last4 = ? where id = ?")
                .params(o.getPaymentMethod().name(), o.getPaymentStatus().name(), o.getPaymentRef(), o.getCardBrand(),
                        o.getCardLast4(), o.getId())
                .update();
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

    /** Orders the simulator still has to move along (a delivery that is READY waits for a driver). */
    public List<Order> active() {
        return load("select " + COLUMNS + " from orders where payment_status <> 'PENDING' and "
                + "(status in ('PLACED', 'PREPARING', 'OUT_FOR_DELIVERY') or (status = 'READY' and fulfillment = 'DELIVERY'))");
    }

    /** Orders for the staff board: everything placed in the last few hours (older ones are long gone). */
    public List<Order> board(Instant since) {
        return load("select " + COLUMNS + " from orders where created_at >= ? and payment_status <> 'PENDING' "
                + "order by seq desc limit 80", ts(since));
    }

    /** Deliveries waiting for a driver, and the ones this driver is on. */
    public List<Order> driverJobs(String driverUserId) {
        return load("select " + COLUMNS + " from orders where fulfillment = 'DELIVERY' and ((status = 'READY' "
                + "and driver_user_id is null) or (driver_user_id = ? and status = 'OUT_FOR_DELIVERY')) "
                + "order by seq", driverUserId);
    }

    /** Display names for customers, for the staff board. */
    public Map<String, String> customerNames(Collection<String> ids) {
        if (ids.isEmpty()) return Map.of();
        Map<String, String> names = new HashMap<>();
        db.sql("select id, name from customers where id in (:ids)").param("ids", List.copyOf(ids))
                .query(rs -> { names.put(rs.getString(1), rs.getString(2)); });
        return names;
    }

    private record Row(String id, String customerId, String branchId, Fulfillment fulfillment, String addressId,
                       java.math.BigDecimal subtotal, java.math.BigDecimal discount, java.math.BigDecimal fee,
                       java.math.BigDecimal total, int redeemed, int earned, Instant createdAt, Instant started,
                       boolean manual, String driverUserId, String driverName, String payMethod, String payStatus,
                       String payRef, String cardBrand, String cardLast4, String promoCode,
                       java.math.BigDecimal promoDiscount) {}

    private List<Order> load(String sql, Object... params) {
        List<Row> rows = db.sql(sql).params(params).query((rs, n) -> new Row(
                rs.getString("id"), rs.getString("customer_id"), rs.getString("branch_id"),
                Fulfillment.valueOf(rs.getString("fulfillment")), rs.getString("address_id"),
                rs.getBigDecimal("subtotal"), rs.getBigDecimal("discount"), rs.getBigDecimal("delivery_fee"),
                rs.getBigDecimal("total"), rs.getInt("points_redeemed"), rs.getInt("points_earned"),
                instant(rs, "created_at"), instant(rs, "delivery_started_at"), rs.getBoolean("kitchen_manual"),
                rs.getString("driver_user_id"), rs.getString("driver_name"), rs.getString("payment_method"),
                rs.getString("payment_status"), rs.getString("payment_ref"), rs.getString("card_brand"),
                rs.getString("card_last4"), rs.getString("promo_code"), rs.getBigDecimal("promo_discount"))).list();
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
                r.earned(), r.createdAt(), events.getOrDefault(r.id(), List.of()), r.started())
                .withAssignments(r.manual(), r.driverUserId(), r.driverName())
                .withPayment(PaymentMethod.valueOf(r.payMethod()), PaymentStatus.valueOf(r.payStatus()), r.payRef(),
                        r.cardBrand(), r.cardLast4())
                .withPromo(r.promoCode(), r.promoDiscount())).toList();
    }
}
