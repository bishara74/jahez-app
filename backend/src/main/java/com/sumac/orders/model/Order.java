package com.sumac.orders.model;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.ArrayList;
import java.util.List;

/** Mutable order aggregate held in memory. Status changes are guarded by the service. */
public class Order {
    private final String id;
    private final String customerId;
    private final String branchId;
    private final List<OrderLine> lines;
    private final BigDecimal subtotal;
    private final BigDecimal discount;
    private final BigDecimal total;
    private final int pointsRedeemed;
    private final int pointsEarned;
    private final Instant createdAt;
    private final List<StatusChange> history = new ArrayList<>();
    private OrderStatus status;

    public Order(String id, String customerId, String branchId, List<OrderLine> lines, BigDecimal subtotal,
                 BigDecimal discount, BigDecimal total, int pointsRedeemed, int pointsEarned, Instant createdAt) {
        this.id = id;
        this.customerId = customerId;
        this.branchId = branchId;
        this.lines = List.copyOf(lines);
        this.subtotal = subtotal;
        this.discount = discount;
        this.total = total;
        this.pointsRedeemed = pointsRedeemed;
        this.pointsEarned = pointsEarned;
        this.createdAt = createdAt;
        setStatus(OrderStatus.PLACED, createdAt);
    }

    public synchronized void setStatus(OrderStatus status, Instant at) {
        this.status = status;
        history.add(new StatusChange(status, at));
    }

    public String getId() { return id; }
    public String getCustomerId() { return customerId; }
    public String getBranchId() { return branchId; }
    public List<OrderLine> getLines() { return lines; }
    public BigDecimal getSubtotal() { return subtotal; }
    public BigDecimal getDiscount() { return discount; }
    public BigDecimal getTotal() { return total; }
    public int getPointsRedeemed() { return pointsRedeemed; }
    public int getPointsEarned() { return pointsEarned; }
    public Instant getCreatedAt() { return createdAt; }
    public synchronized OrderStatus getStatus() { return status; }
    public synchronized List<StatusChange> getHistory() { return List.copyOf(history); }

    /** Instant of the most recent status change, used by the auto-advance scheduler. */
    public synchronized Instant lastChangeAt() { return history.get(history.size() - 1).at(); }
}
