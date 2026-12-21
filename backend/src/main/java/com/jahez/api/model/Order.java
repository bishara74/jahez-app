package com.jahez.api.model;

import com.fasterxml.jackson.annotation.JsonIgnore;
import com.fasterxml.jackson.annotation.JsonInclude;
import com.jahez.api.payments.PaymentMethod;
import com.jahez.api.payments.PaymentStatus;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.ArrayList;
import java.util.List;

/** An order and its status history. Loaded from and saved to the database by OrderStore. */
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
    private final List<StatusChange> history;
    private OrderStatus status;
    private Instant deliveryStartedAt;
    private boolean kitchenManual;
    private String driverUserId;
    private String driverName;
    private PaymentMethod paymentMethod = PaymentMethod.CASH;
    private PaymentStatus paymentStatus = PaymentStatus.DUE;
    private String paymentRef;
    private String cardBrand;
    private String cardLast4;
    private String promoCode;
    private BigDecimal promoDiscount = BigDecimal.ZERO;
    /** Stars the customer gave, once rated. */
    private Integer rating;
    /** Only right after placing a hosted-checkout card order: where the customer pays. Not stored. */
    private String paymentUrl;

    /** A new order, just placed. */
    public Order(String id, String customerId, String branchId, Fulfillment fulfillment, String addressId,
                 List<OrderLine> lines, BigDecimal subtotal, BigDecimal discount, BigDecimal deliveryFee,
                 BigDecimal total, int pointsRedeemed, int pointsEarned, Instant createdAt) {
        this(id, customerId, branchId, fulfillment, addressId, lines, subtotal, discount, deliveryFee, total,
                pointsRedeemed, pointsEarned, createdAt, List.of(), null);
        setStatus(OrderStatus.PLACED, createdAt);
    }

    /** An order read back from the database. */
    public Order(String id, String customerId, String branchId, Fulfillment fulfillment, String addressId,
                 List<OrderLine> lines, BigDecimal subtotal, BigDecimal discount, BigDecimal deliveryFee,
                 BigDecimal total, int pointsRedeemed, int pointsEarned, Instant createdAt,
                 List<StatusChange> history, Instant deliveryStartedAt) {
        this.id = id;
        this.customerId = customerId;
        this.branchId = branchId;
        this.fulfillment = fulfillment;
        this.addressId = addressId;
        this.lines = List.copyOf(lines);
        this.subtotal = subtotal;
        this.discount = discount;
        this.deliveryFee = deliveryFee;
        this.total = total;
        this.pointsRedeemed = pointsRedeemed;
        this.pointsEarned = pointsEarned;
        this.createdAt = createdAt;
        this.history = new ArrayList<>(history);
        this.status = history.isEmpty() ? null : history.get(history.size() - 1).status();
        this.deliveryStartedAt = deliveryStartedAt;
    }

    public void setStatus(OrderStatus status, Instant at) {
        this.status = status;
        history.add(new StatusChange(status, at));
    }

    /** Called when the driver leaves the branch. */
    public void startDelivery(Instant at) {
        this.deliveryStartedAt = at;
        setStatus(OrderStatus.OUT_FOR_DELIVERY, at);
    }

    /** Staff took over the kitchen steps for this order. */
    public void takeOverKitchen() { this.kitchenManual = true; }

    /** A driver account accepted the delivery. */
    public void assignDriver(String userId, String name) {
        this.driverUserId = userId;
        this.driverName = name;
    }

    /** Restores staff and driver assignments read from the database. */
    public Order withAssignments(boolean kitchenManual, String driverUserId, String driverName) {
        this.kitchenManual = kitchenManual;
        this.driverUserId = driverUserId;
        this.driverName = driverName;
        return this;
    }

    /** Sets how the order is paid and where that stands. */
    public Order withPayment(PaymentMethod method, PaymentStatus status, String ref, String brand, String last4) {
        this.paymentMethod = method;
        this.paymentStatus = status;
        this.paymentRef = ref;
        this.cardBrand = brand;
        this.cardLast4 = last4;
        return this;
    }

    public Order withPromo(String code, BigDecimal discount) {
        this.promoCode = code;
        this.promoDiscount = discount == null ? BigDecimal.ZERO : discount;
        return this;
    }

    public void setRating(Integer stars) { this.rating = stars; }

    @JsonInclude(JsonInclude.Include.NON_NULL)
    public String getPromoCode() { return promoCode; }
    public BigDecimal getPromoDiscount() { return promoDiscount; }

    @JsonInclude(JsonInclude.Include.NON_NULL)
    public Integer getRating() { return rating; }

    @JsonIgnore
    public boolean isDelivery() { return fulfillment == Fulfillment.DELIVERY; }

    public void setPaymentStatus(PaymentStatus status) { this.paymentStatus = status; }

    public void setPaymentUrl(String url) { this.paymentUrl = url; }

    public PaymentMethod getPaymentMethod() { return paymentMethod; }
    public PaymentStatus getPaymentStatus() { return paymentStatus; }
    public String getCardBrand() { return cardBrand; }
    public String getCardLast4() { return cardLast4; }

    @JsonInclude(JsonInclude.Include.NON_NULL)
    public String getPaymentUrl() { return paymentUrl; }

    @JsonIgnore
    public String getPaymentRef() { return paymentRef; }

    @JsonIgnore
    public boolean isKitchenManual() { return kitchenManual; }

    @JsonIgnore
    public String getDriverUserId() { return driverUserId; }

    /** Name of the driver account delivering this order, if a real driver took it. */
    public String getDriverName() { return driverName; }

    public String getId() { return id; }
    public Fulfillment getFulfillment() { return fulfillment; }
    public String getAddressId() { return addressId; }
    public BigDecimal getDeliveryFee() { return deliveryFee; }
    public String getCustomerId() { return customerId; }
    public String getBranchId() { return branchId; }
    public List<OrderLine> getLines() { return lines; }
    public BigDecimal getSubtotal() { return subtotal; }
    public BigDecimal getDiscount() { return discount; }
    public BigDecimal getTotal() { return total; }
    public int getPointsRedeemed() { return pointsRedeemed; }
    public int getPointsEarned() { return pointsEarned; }
    public Instant getCreatedAt() { return createdAt; }
    public OrderStatus getStatus() { return status; }
    public List<StatusChange> getHistory() { return List.copyOf(history); }

    @JsonIgnore
    public Instant getDeliveryStartedAt() { return deliveryStartedAt; }

    /** Instant of the most recent status change, used by the auto-advance scheduler. */
    @JsonIgnore
    public Instant lastChangeAt() { return history.get(history.size() - 1).at(); }
}
