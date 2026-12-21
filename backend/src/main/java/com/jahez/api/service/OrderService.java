package com.jahez.api.service;

import com.jahez.api.ai.DriverUpdates;
import com.jahez.api.data.OrderStore;
import com.jahez.api.model.*;
import com.jahez.api.payments.PaymentException;
import com.jahez.api.payments.PaymentMethod;
import com.jahez.api.payments.PaymentService;
import com.jahez.api.payments.PaymentStatus;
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
    /** How long a ready delivery waits for a driver account before the simulated driver takes it. */
    private final Duration driverWait;
    /** Staff-managed orders fall back to the timer if nobody touches them for this long. */
    private static final Duration MANUAL_GRACE = Duration.ofMinutes(5);
    /** A real driver who never taps "Delivered" gets this long past the planned drive. */
    private static final Duration DRIVER_GRACE = Duration.ofMinutes(2);
    /** Last location shared by a driver account, per order. */
    private final java.util.Map<String, SharedLocation> shared = new java.util.concurrent.ConcurrentHashMap<>();

    private record SharedLocation(GeoPoint point, Instant at) {}
    private final int pointsPerShekel;
    private final Clock clock;
    private final OrderStore store;
    private final DriverUpdates updates;
    private List<OrderEvents> events = List.of();
    private com.jahez.api.engage.PromoService promos;
    /** Null in plain unit tests: every order is then cash. */
    private PaymentService payments;
    /** Lets the once-a-second simulator skip the database when nothing is in progress. */
    private volatile boolean mightHaveActive = true;

    @Autowired
    public OrderService(CatalogService catalog, LoyaltyService loyalty, RouteService routes, OrderStore store,
                        DriverUpdates updates,
                        @Value("${jahez.orders.step-seconds:8}") long stepSeconds,
                        @Value("${jahez.delivery.drive-seconds:45}") long driveSeconds,
                        @Value("${jahez.delivery.driver-wait-seconds:15}") long driverWaitSeconds,
                        @Value("${jahez.loyalty.points-per-shekel:10}") int pointsPerShekel) {
        this(catalog, loyalty, routes, store, updates, Duration.ofSeconds(stepSeconds), Duration.ofSeconds(driveSeconds),
                Duration.ofSeconds(driverWaitSeconds), pointsPerShekel, Clock.systemUTC());
    }

    OrderService(CatalogService catalog, LoyaltyService loyalty, RouteService routes, OrderStore store,
                 DriverUpdates updates, Duration step, Duration drive, Duration driverWait, int pointsPerShekel,
                 Clock clock) {
        this.driverWait = driverWait;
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

    public Order place(String customerId, String branchId, Fulfillment fulfillment, String addressId,
                       List<LineRequest> requested, int redeemPoints) {
        return place(customerId, branchId, fulfillment, addressId, requested, redeemPoints, PaymentMethod.CASH, null, null);
    }

    public synchronized Order place(String customerId, String branchId, Fulfillment fulfillment, String addressId,
                       List<LineRequest> requested, int redeemPoints, PaymentMethod method, String cardToken,
                       String promoCode) {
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
            if (item.soldOut()) throw new BadRequestException(item.nameEn() + " just sold out. Remove it to continue.");
            BigDecimal lineTotal = item.price().multiply(BigDecimal.valueOf(r.quantity()));
            lines.add(new OrderLine(item.id(), item.nameEn(), item.nameAr(), item.emoji(), r.quantity(),
                    item.price(), lineTotal));
            subtotal = subtotal.add(lineTotal);
        }

        BigDecimal discount = BigDecimal.valueOf(redeemPoints / POINTS_PER_SHEKEL_DISCOUNT);
        if (discount.compareTo(subtotal) > 0) throw new BadRequestException("Discount is larger than the order");
        BigDecimal food = subtotal.subtract(discount);
        BigDecimal fee = fulfillment == Fulfillment.DELIVERY ? DELIVERY_FEE : BigDecimal.ZERO;
        com.jahez.api.engage.PromoService.Quote promo = promoCode == null || promoCode.isBlank() || promos == null
                ? null : promos.quote(customerId, promoCode, subtotal, food, fulfillment, fee);
        BigDecimal promoOff = promo == null ? BigDecimal.ZERO : promo.discount();
        if (promo != null) food = food.subtract(promo.foodPart());
        BigDecimal total = food.add(fee).subtract(promoOff.subtract(promo == null ? BigDecimal.ZERO : promo.foodPart()))
                .setScale(2, RoundingMode.HALF_UP);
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
        if (promo != null) order.withPromo(promo.code(), promoOff);
        if (payments != null) {
            try {
                payments.pay(order, method == null ? PaymentMethod.CASH : method, cardToken);
            } catch (PaymentException e) {
                if (redeemPoints > 0) {
                    loyalty.refund(customerId, redeemPoints, "Refund for " + id, "استرداد للطلب " + id);
                }
                throw e;
            }
        }
        store.insert(order, seq);
        mightHaveActive = true;
        publish(order);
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
        complete(o);
        return o;
    }

    public synchronized Order cancel(String id) {
        Order o = get(id);
        if (o.getStatus() != OrderStatus.PLACED) throw new BadRequestException("Only new orders can be cancelled");
        return cancelNow(o);
    }

    private Order cancelNow(Order o) {
        o.setStatus(OrderStatus.CANCELLED, clock.instant());
        if (payments != null) payments.cancelled(o);
        store.saveStatus(o);
        if (o.getPointsRedeemed() > 0) {
            loyalty.refund(o.getCustomerId(), o.getPointsRedeemed(), "Refund for " + o.getId(), "استرداد للطلب " + o.getId());
        }
        publish(o);
        return o;
    }

    /**
     * The customer is back from the card provider's page. Paid: the kitchen starts. Declined or abandoned:
     * the order is cancelled and any points are returned.
     */
    public synchronized Order confirmPayment(String id) {
        Order o = get(id);
        if (payments == null || o.getPaymentStatus() != PaymentStatus.PENDING) return o;
        PaymentStatus result = payments.confirm(o);
        if (result == PaymentStatus.PAID) {
            store.savePayment(o);
            mightHaveActive = true;
            publish(o);
        } else if (result == PaymentStatus.FAILED) {
            cancelNow(o);
            o.setPaymentStatus(PaymentStatus.FAILED);
            store.savePayment(o);
        }
        return o;
    }

    // ---- Branch staff ----

    /** Open orders plus the last six hours of finished ones, newest first. */
    public List<Order> board() {
        return store.board(clock.instant().minus(Duration.ofHours(6)));
    }

    public java.util.Map<String, String> customerNames(List<Order> orders) {
        return store.customerNames(orders.stream().map(Order::getCustomerId).collect(java.util.stream.Collectors.toSet()));
    }

    /** Staff start cooking a new order; from now on staff move it along by hand. */
    public synchronized Order accept(String id) {
        Order o = get(id);
        if (o.getStatus() != OrderStatus.PLACED) throw new BadRequestException("Order " + id + " was already accepted");
        o.takeOverKitchen();
        o.setStatus(OrderStatus.PREPARING, clock.instant());
        save(o);
        return o;
    }

    /** Staff mark food ready: pickup orders wait for the customer, deliveries for a driver. */
    public synchronized Order markReady(String id) {
        Order o = get(id);
        if (o.getStatus() != OrderStatus.PREPARING) throw new BadRequestException("Order " + id + " isn't being prepared");
        o.takeOverKitchen();
        o.setStatus(OrderStatus.READY, clock.instant());
        save(o);
        mightHaveActive = true;
        return o;
    }

    /** Staff turn down a new order (sold out, closing); points used are refunded. */
    public synchronized Order reject(String id) {
        Order o = get(id);
        if (o.getStatus() != OrderStatus.PLACED) throw new BadRequestException("Only new orders can be rejected");
        o.takeOverKitchen();
        return cancelNow(o);
    }

    // ---- Drivers ----

    public List<Order> driverJobs(String driverUserId) {
        return store.driverJobs(driverUserId);
    }

    /** A driver account takes a ready delivery and sets off. */
    public synchronized Order acceptDelivery(String id, String driverUserId, String driverName) {
        Order o = get(id);
        if (o.getFulfillment() != Fulfillment.DELIVERY || o.getStatus() != OrderStatus.READY
                || o.getDriverUserId() != null) {
            throw new BadRequestException("Another driver already took order " + id);
        }
        o.assignDriver(driverUserId, driverName);
        o.startDelivery(clock.instant());
        save(o);
        mightHaveActive = true;
        return o;
    }

    public synchronized Order markDelivered(String id, String driverUserId) {
        Order o = get(id);
        if (o.getStatus() != OrderStatus.OUT_FOR_DELIVERY || !driverUserId.equals(o.getDriverUserId())) {
            throw new BadRequestException("Order " + id + " isn't yours to deliver");
        }
        o.setStatus(OrderStatus.DELIVERED, clock.instant());
        complete(o);
        shared.remove(id);
        return o;
    }

    /** The driver's phone shares its location; tracking shows it instead of the simulated position. */
    public void shareLocation(String id, String driverUserId, GeoPoint point) {
        Order o = get(id);
        if (o.getStatus() != OrderStatus.OUT_FOR_DELIVERY || !driverUserId.equals(o.getDriverUserId())) {
            throw new BadRequestException("Order " + id + " isn't yours to deliver");
        }
        shared.put(id, new SharedLocation(point, clock.instant()));
        for (OrderEvents e : events) {
            try {
                e.driverLocation(o, point);
            } catch (RuntimeException ex) {
                // Best effort; tracking still answers from the shared map.
            }
        }
    }

    @Autowired(required = false)
    public void setPayments(PaymentService payments) {
        this.payments = payments;
    }

    @Autowired(required = false)
    public void setEvents(List<OrderEvents> events) {
        this.events = events == null ? List.of() : List.copyOf(events);
    }

    @Autowired(required = false)
    public void setPromos(com.jahez.api.engage.PromoService promos) {
        this.promos = promos;
    }

    /** Persists a status change and tells open apps about it. */
    private void save(Order o) {
        store.saveStatus(o);
        publish(o);
    }

    private void publish(Order o) {
        for (OrderEvents e : events) {
            try {
                e.changed(o);
            } catch (RuntimeException ex) {
                // A dropped socket or a failed inbox write must never undo an order change.
            }
        }
    }

    /** The customer has the food: settle cash and credit points, then tell open apps, which re-read the balance. */
    private void complete(Order o) {
        if (payments != null) payments.handedOver(o);
        store.saveStatus(o);
        credit(o);
        publish(o);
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
        SharedLocation live = shared.get(o.getId());
        if (s == OrderStatus.OUT_FOR_DELIVERY && live != null && live.at().isAfter(now.minusSeconds(60))) {
            // A real driver's phone: place them where they are, and measure progress by distance left.
            double total = RouteService.metres(branch.location(), address.location());
            double left = RouteService.metres(live.point(), address.location());
            progress = total <= 0 ? 1 : Math.max(0, Math.min(1, 1 - left / total));
            eta = Math.round(left / 6.0); // about 20 km/h through town
        } else if (s == OrderStatus.OUT_FOR_DELIVERY) {
            long elapsed = Duration.between(o.getDeliveryStartedAt(), now).toMillis();
            progress = drive.isZero() ? 1 : Math.min(1.0, (double) elapsed / drive.toMillis());
            eta = Math.max(0, (drive.toMillis() - elapsed) / 1000);
        } else if (s == OrderStatus.DELIVERED) {
            progress = 1;
            eta = 0;
        } else {
            progress = 0;
            long kitchenLeft = Duration.between(now, o.lastChangeAt().plus(step)).toMillis();
            int stepsAfter = s == OrderStatus.PLACED ? 1 : 0;
            long wait = s == OrderStatus.READY ? Math.max(0, Duration.between(now, o.lastChangeAt().plus(driverWait))
                    .toMillis()) : driverWait.toMillis();
            eta = s == OrderStatus.CANCELLED ? 0
                    : ((s == OrderStatus.READY ? 0 : Math.max(0, kitchenLeft)) + stepsAfter * step.toMillis() + wait
                    + drive.toMillis()) / 1000;
        }
        RouteService.Position pos = live != null && s == OrderStatus.OUT_FOR_DELIVERY
                && live.at().isAfter(now.minusSeconds(60))
                ? new RouteService.Position(live.point(), RouteService.along(route, progress).heading())
                : RouteService.along(route, progress);
        Driver driver = o.getDriverName() != null
                ? new Driver(o.getDriverName(), o.getDriverName(), "Scooter", "سكوتر", "J-" + Math.floorMod(
                        o.getDriverUserId().hashCode(), 900) + 100, 5.0)
                : catalog.driverFor(o.getId());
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
            Instant last = o.lastChangeAt();
            Duration wait = o.isKitchenManual() ? MANUAL_GRACE : step;
            if ((s == OrderStatus.PLACED || s == OrderStatus.PREPARING) && !now.isBefore(last.plus(wait))) {
                o.setStatus(s.next(o.getFulfillment()), now);
                save(o);
            } else if (s == OrderStatus.READY && o.getFulfillment() == Fulfillment.DELIVERY
                    && o.getDriverUserId() == null && !now.isBefore(last.plus(driverWait))) {
                o.startDelivery(now); // no driver account took it: the simulated driver goes
                save(o);
            } else if (s == OrderStatus.OUT_FOR_DELIVERY) {
                Duration limit = o.getDriverUserId() == null ? drive : drive.plus(DRIVER_GRACE);
                if (!now.isBefore(o.getDeliveryStartedAt().plus(limit))) {
                    o.setStatus(OrderStatus.DELIVERED, now);
                    complete(o);
                    shared.remove(o.getId());
                }
            }
        }
    }
}
