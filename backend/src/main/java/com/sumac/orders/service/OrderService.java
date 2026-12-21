package com.sumac.orders.service;

import com.sumac.orders.model.MenuItem;
import com.sumac.orders.model.Order;
import com.sumac.orders.model.OrderLine;
import com.sumac.orders.model.OrderStatus;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.atomic.AtomicInteger;

@Service
public class OrderService {

    /** 100 points are worth 1 ILS at checkout. */
    public static final int POINTS_PER_SHEKEL_DISCOUNT = 100;

    public record LineRequest(String menuItemId, int quantity) {}

    private final CatalogService catalog;
    private final LoyaltyService loyalty;
    private final Duration step;
    private final int pointsPerShekel;
    private final Clock clock;
    private final Map<String, Order> orders = new ConcurrentHashMap<>();
    private final AtomicInteger sequence = new AtomicInteger(1040);

    @Autowired
    public OrderService(CatalogService catalog, LoyaltyService loyalty,
                        @Value("${sumac.orders.step-seconds:8}") long stepSeconds,
                        @Value("${sumac.loyalty.points-per-shekel:10}") int pointsPerShekel) {
        this(catalog, loyalty, Duration.ofSeconds(stepSeconds), pointsPerShekel, Clock.systemUTC());
    }

    OrderService(CatalogService catalog, LoyaltyService loyalty, Duration step, int pointsPerShekel, Clock clock) {
        this.catalog = catalog;
        this.loyalty = loyalty;
        this.step = step;
        this.pointsPerShekel = pointsPerShekel;
        this.clock = clock;
    }

    public Order place(String customerId, String branchId, List<LineRequest> requested, int redeemPoints) {
        if (requested == null || requested.isEmpty()) throw new BadRequestException("Order has no items");
        if (!catalog.branchExists(branchId)) throw new BadRequestException("Unknown branch: " + branchId);
        if (redeemPoints < 0 || redeemPoints % POINTS_PER_SHEKEL_DISCOUNT != 0)
            throw new BadRequestException("redeemPoints must be a non-negative multiple of " + POINTS_PER_SHEKEL_DISCOUNT);

        List<OrderLine> lines = new ArrayList<>();
        BigDecimal subtotal = BigDecimal.ZERO;
        for (LineRequest r : requested) {
            if (r.quantity() < 1 || r.quantity() > 20) throw new BadRequestException("Quantity must be 1-20");
            MenuItem item = catalog.item(r.menuItemId())
                    .orElseThrow(() -> new BadRequestException("Unknown menu item: " + r.menuItemId()));
            BigDecimal lineTotal = item.price().multiply(BigDecimal.valueOf(r.quantity()));
            lines.add(new OrderLine(item.id(), item.nameEn(), item.nameAr(), item.emoji(), r.quantity(),
                    item.price(), lineTotal));
            subtotal = subtotal.add(lineTotal);
        }

        BigDecimal discount = BigDecimal.valueOf(redeemPoints / POINTS_PER_SHEKEL_DISCOUNT);
        if (discount.compareTo(subtotal) > 0) throw new BadRequestException("Discount is larger than the order");
        BigDecimal total = subtotal.subtract(discount).setScale(2, RoundingMode.HALF_UP);
        int earned = total.multiply(BigDecimal.valueOf(pointsPerShekel)).intValue();

        String id = "S-" + sequence.incrementAndGet();
        if (redeemPoints > 0) {
            loyalty.spend(customerId, redeemPoints, "Discount on order " + id, "خصم على الطلب " + id);
        }
        Order order = new Order(id, customerId, branchId, lines, subtotal.setScale(2, RoundingMode.HALF_UP),
                discount.setScale(2, RoundingMode.HALF_UP), total, redeemPoints, earned, clock.instant());
        orders.put(id, order);
        return order;
    }

    public Order get(String id) {
        Order o = orders.get(id);
        if (o == null) throw new NotFoundException("Order not found: " + id);
        return o;
    }

    public List<Order> forCustomer(String customerId) {
        return orders.values().stream()
                .filter(o -> o.getCustomerId().equals(customerId))
                .sorted(Comparator.comparing(Order::getCreatedAt).reversed())
                .toList();
    }

    /** Customer confirms pickup; this is when loyalty points are credited. */
    public Order pickUp(String id) {
        Order o = get(id);
        synchronized (o) {
            if (o.getStatus() != OrderStatus.READY) throw new BadRequestException("Order is not ready yet");
            o.setStatus(OrderStatus.PICKED_UP, clock.instant());
        }
        loyalty.earn(o.getCustomerId(), o.getPointsEarned(), "Order " + o.getId(), "الطلب " + o.getId());
        return o;
    }

    public Order cancel(String id) {
        Order o = get(id);
        synchronized (o) {
            if (o.getStatus() != OrderStatus.PLACED) throw new BadRequestException("Only new orders can be cancelled");
            o.setStatus(OrderStatus.CANCELLED, clock.instant());
        }
        if (o.getPointsRedeemed() > 0) {
            loyalty.earn(o.getCustomerId(), o.getPointsRedeemed(), "Refund for " + o.getId(), "استرداد للطلب " + o.getId());
        }
        return o;
    }

    /** Simulates the kitchen: moves PLACED -> PREPARING -> READY, one step per interval. */
    @Scheduled(fixedDelay = 1000)
    public void advance() {
        Instant now = clock.instant();
        for (Order o : orders.values()) {
            synchronized (o) {
                OrderStatus s = o.getStatus();
                if ((s == OrderStatus.PLACED || s == OrderStatus.PREPARING)
                        && !now.isBefore(o.lastChangeAt().plus(step))) {
                    o.setStatus(s.next(), now);
                }
            }
        }
    }
}
