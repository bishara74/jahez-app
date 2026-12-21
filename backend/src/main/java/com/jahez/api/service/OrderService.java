package com.jahez.api.service;

import com.jahez.api.ai.DriverUpdates;
import com.jahez.api.data.OrderStore;
import com.jahez.api.model.*;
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
import java.util.List;

@Service
public class OrderService {

    /** 100 points are worth 1 ILS at checkout. */
    public static final int POINTS_PER_SHEKEL_DISCOUNT = 100;
    public static final BigDecimal DELIVERY_FEE = new BigDecimal("8.00");

    public record LineRequest(String menuItemId, int quantity) {}

    private final CatalogService catalog;
    private final LoyaltyService loyalty;
    private final RouteService routes;
    private final Duration step;
    private final Duration drive;
    private final int pointsPerShekel;
    private final Clock clock;
    private final OrderStore store;
    private final DriverUpdates updates;
    /** Lets the once-a-second simulator skip the database when nothing is in progress. */
    private volatile boolean mightHaveActive = true;

    @Autowired
    public OrderService(CatalogService catalog, LoyaltyService loyalty, RouteService routes, OrderStore store,
                        DriverUpdates updates,
                        @Value("${jahez.orders.step-seconds:8}") long stepSeconds,
                        @Value("${jahez.delivery.drive-seconds:45}") long driveSeconds,
                        @Value("${jahez.loyalty.points-per-shekel:10}") int pointsPerShekel) {
        this(catalog, loyalty, routes, store, updates, Duration.ofSeconds(stepSeconds), Duration.ofSeconds(driveSeconds),
                pointsPerShekel, Clock.systemUTC());
    }

    OrderService(CatalogService catalog, LoyaltyService loyalty, RouteService routes, OrderStore store,
                 DriverUpdates updates, Duration step, Duration drive, int pointsPerShekel, Clock clock) {
        this.store = store;
        this.updates = updates;
        this.catalog = catalog;
        this.loyalty = loyalty;
        this.routes = routes;
        this.step = step;
        this.drive = drive;
        this.pointsPerShekel = pointsPerShekel;
        this.clock = clock;
    }

    public synchronized Order place(String customerId, String branchId, Fulfillment fulfillment, String addressId,
                       List<LineRequest> requested, int redeemPoints) {
        if (requested == null || requested.isEmpty()) throw new BadRequestException("Order has no items");
        if (!catalog.branchExists(branchId)) throw new BadRequestException("Unknown branch: " + branchId);
        if (fulfillment == null) fulfillment = Fulfillment.PICKUP;
        if (fulfillment == Fulfillment.DELIVERY && (addressId == null || catalog.address(addressId).isEmpty()))
            throw new BadRequestException("Delivery orders need a saved address");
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
        BigDecimal food = subtotal.subtract(discount);
        BigDecimal fee = fulfillment == Fulfillment.DELIVERY ? DELIVERY_FEE : BigDecimal.ZERO;
        BigDecimal total = food.add(fee).setScale(2, RoundingMode.HALF_UP);
        int earned = food.multiply(BigDecimal.valueOf(pointsPerShekel)).intValue(); // no points on the fee

        int seq = store.nextSeq();
        String id = "J-" + seq;
        if (redeemPoints > 0) {
            loyalty.spend(customerId, redeemPoints, "Discount on order " + id, "خصم على الطلب " + id);
        }
        Order order = new Order(id, customerId, branchId, fulfillment,
                fulfillment == Fulfillment.DELIVERY ? addressId : null, lines,
                subtotal.setScale(2, RoundingMode.HALF_UP), discount.setScale(2, RoundingMode.HALF_UP),
                fee.setScale(2, RoundingMode.HALF_UP), total, redeemPoints, earned, clock.instant());
        store.insert(order, seq);
        mightHaveActive = true;
        return order;
    }

    public Order get(String id) {
        return store.find(id).orElseThrow(() -> new NotFoundException("Order not found: " + id));
    }

    public List<Order> forCustomer(String customerId) {
        return store.forCustomer(customerId);
    }

    /** Customer confirms pickup; this is when loyalty points are credited. */
    public synchronized Order pickUp(String id) {
        Order o = get(id);
        if (o.getFulfillment() != Fulfillment.PICKUP || o.getStatus() != OrderStatus.READY)
            throw new BadRequestException("Order is not ready for pickup");
        o.setStatus(OrderStatus.PICKED_UP, clock.instant());
        store.saveStatus(o);
        credit(o);
        return o;
    }

    public synchronized Order cancel(String id) {
        Order o = get(id);
        if (o.getStatus() != OrderStatus.PLACED) throw new BadRequestException("Only new orders can be cancelled");
        o.setStatus(OrderStatus.CANCELLED, clock.instant());
        store.saveStatus(o);
        if (o.getPointsRedeemed() > 0) {
            loyalty.earn(o.getCustomerId(), o.getPointsRedeemed(), "Refund for " + o.getId(), "استرداد للطلب " + o.getId());
        }
        return o;
    }

    private void credit(Order o) {
        loyalty.earn(o.getCustomerId(), o.getPointsEarned(), "Order " + o.getId(), "الطلب " + o.getId());
    }

    /** Live driver position for a delivery order. */
    public DeliveryTracking tracking(String id) {
        Order o = get(id);
        if (o.getFulfillment() != Fulfillment.DELIVERY) throw new BadRequestException("Not a delivery order");
        Branch branch = catalog.branch(o.getBranchId()).orElseThrow();
        Address address = catalog.address(o.getAddressId()).orElseThrow();
        Instant now = clock.instant();

        List<GeoPoint> route = plannedRoute(o, branch, address);
        double progress;
        long eta;
        OrderStatus s = o.getStatus();
        if (s == OrderStatus.OUT_FOR_DELIVERY) {
            long elapsed = Duration.between(o.getDeliveryStartedAt(), now).toMillis();
            progress = Math.min(1.0, (double) elapsed / drive.toMillis());
            eta = Math.max(0, (drive.toMillis() - elapsed) / 1000);
        } else if (s == OrderStatus.DELIVERED) {
            progress = 1;
            eta = 0;
        } else {
            progress = 0;
            long kitchenLeft = Duration.between(now, o.lastChangeAt().plus(step)).toMillis();
            int stepsAfter = s == OrderStatus.PLACED ? 1 : 0;
            eta = s == OrderStatus.CANCELLED ? 0
                    : (Math.max(0, kitchenLeft) + stepsAfter * step.toMillis() + drive.toMillis()) / 1000;
        }
        RouteService.Position pos = RouteService.along(route, progress);
        Driver driver = catalog.driverFor(o.getId());
        StreetName street = routes.street(branch.id(), address.id(), progress);
        return new DeliveryTracking(o.getId(), s, driver, branch.location(), address.location(), route,
                pos.point(), pos.heading(), progress, eta, street,
                updates.update(o, driver, branch, address, street, progress));
    }

    private List<GeoPoint> plannedRoute(Order o, Branch branch, Address address) {
        return routes.route(branch.id(), address.id(), branch.location(), address.location(), o.getId().hashCode());
    }

    /** Simulates the kitchen and the driver, one step per interval. */
    @Scheduled(fixedDelay = 1000)
    public synchronized void advance() {
        if (!mightHaveActive) return;
        Instant now = clock.instant();
        List<Order> active = store.active();
        if (active.isEmpty()) {
            mightHaveActive = false;
            return;
        }
        for (Order o : active) {
            OrderStatus s = o.getStatus();
            if ((s == OrderStatus.PLACED || s == OrderStatus.PREPARING)
                    && !now.isBefore(o.lastChangeAt().plus(step))) {
                OrderStatus next = s.next(o.getFulfillment());
                if (next == OrderStatus.OUT_FOR_DELIVERY) o.startDelivery(now);
                else o.setStatus(next, now);
                store.saveStatus(o);
            } else if (s == OrderStatus.OUT_FOR_DELIVERY && !now.isBefore(o.getDeliveryStartedAt().plus(drive))) {
                o.setStatus(OrderStatus.DELIVERED, now);
                store.saveStatus(o);
                credit(o);
            }
        }
    }
}
