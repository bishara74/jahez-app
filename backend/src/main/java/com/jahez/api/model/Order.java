package com.jahez.api.model;

import com.fasterxml.jackson.annotation.JsonIgnore;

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
    private final Fulfillment fulfillment;
    private final String addressId;
    private final BigDecimal deliveryFee;
    private final List<StatusChange> history = new ArrayList<>();
    private OrderStatus status;
    private List<GeoPoint> route = List.of();
    private Instant deliveryStartedAt;

    public Order(String id, String customerId, String branchId, Fulfillment fulfillment, String addressId,
                 List<OrderLine> lines, BigDecimal subtotal, BigDecimal discount, BigDecimal deliveryFee,
                 BigDecimal total, int pointsRedeemed, int pointsEarned, Instant createdAt) {
        this.id = id;
        this.fulfillment = fulfillment;
        this.addressId = addressId;
        this.deliveryFee = deliveryFee;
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
    public Fulfillment getFulfillment() { return fulfillment; }
    public String getAddressId() { return addressId; }
    public BigDecimal getDeliveryFee() { return deliveryFee; }

    @JsonIgnore
    public synchronized List<GeoPoint> getRoute() { return route; }

    @JsonIgnore
    public synchronized Instant getDeliveryStartedAt() { return deliveryStartedAt; }

    /** Called when the driver leaves the branch. */
    public synchronized void startDelivery(List<GeoPoint> route, Instant at) {
        this.route = List.copyOf(route);
        this.deliveryStartedAt = at;
        setStatus(OrderStatus.OUT_FOR_DELIVERY, at);
    }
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
    @JsonIgnore
    public synchronized Instant lastChangeAt() { return history.get(history.size() - 1).at(); }
}
