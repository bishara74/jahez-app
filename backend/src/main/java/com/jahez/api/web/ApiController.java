package com.jahez.api.web;

import com.jahez.api.auth.CurrentUser;
import com.jahez.api.model.*;
import com.jahez.api.engage.RatingService;
import com.jahez.api.payments.PaymentMethod;
import com.jahez.api.service.CatalogService;
import com.jahez.api.service.LoyaltyService;
import com.jahez.api.service.NotFoundException;
import com.jahez.api.service.OrderService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api")
public class ApiController {

    public record OrderLineRequest(@NotBlank String menuItemId, @Min(1) int quantity) {}

    public record PlaceOrderRequest(@NotBlank String branchId, Fulfillment fulfillment,
                                    String addressId, @NotEmpty List<@NotNull @Valid OrderLineRequest> items,
                                    @Min(0) int redeemPoints, PaymentRequest payment, String promoCode) {}

    /** How to pay. cardToken comes from the app's card form (never a card number). Missing means cash. */
    public record PaymentRequest(PaymentMethod method, String cardToken) {}

    public record RedeemRequest(@NotBlank String rewardId) {}

    private final CatalogService catalog;
    private final OrderService orders;
    private final LoyaltyService loyalty;
    private final RatingService ratings;

    public ApiController(CatalogService catalog, OrderService orders, LoyaltyService loyalty, RatingService ratings) {
        this.catalog = catalog;
        this.orders = orders;
        this.loyalty = loyalty;
        this.ratings = ratings;
    }

    @GetMapping("/health")
    public Map<String, String> health() { return Map.of("status", "ok"); }

    @GetMapping("/brands")
    public List<Brand> brands() { return catalog.brands(); }

    @GetMapping("/branches")
    public List<Branch> branches() { return catalog.branches(); }

    @GetMapping("/menu")
    public List<MenuItem> menu(@RequestParam(required = false) String brandId) { return catalog.menu(brandId); }

    @GetMapping("/menu/{id}")
    public MenuItem menuItem(@PathVariable String id) {
        return catalog.item(id).orElseThrow(() -> new NotFoundException("Menu item not found: " + id));
    }

    @PostMapping("/orders")
    @ResponseStatus(HttpStatus.CREATED)
    public Order placeOrder(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody PlaceOrderRequest req) {
        String customer = CurrentUser.of(jwt).id();
        List<OrderService.LineRequest> lines = req.items().stream()
                .map(l -> new OrderService.LineRequest(l.menuItemId(), l.quantity())).toList();
        PaymentMethod method = req.payment() == null || req.payment().method() == null
                ? PaymentMethod.CASH : req.payment().method();
        return orders.place(customer, req.branchId(), req.fulfillment(), req.addressId(), lines, req.redeemPoints(),
                method, req.payment() == null ? null : req.payment().cardToken(), req.promoCode());
    }

    /** Called when the customer returns from the card provider's page. */
    @PostMapping("/orders/{id}/payment")
    public Order confirmPayment(@AuthenticationPrincipal Jwt jwt, @PathVariable String id) {
        mine(jwt, id);
        return orders.confirmPayment(id);
    }

    @GetMapping("/orders")
    public List<Order> myOrders(@AuthenticationPrincipal Jwt jwt) {
        return withRatings(orders.forCustomer(CurrentUser.of(jwt).id()));
    }

    /** Loads an order the signed-in user may see. */
    private Order visible(Jwt jwt, String id) {
        Order o = orders.get(id);
        CurrentUser.of(jwt).mustOwn(o.getCustomerId(), "Order");
        withRatings(List.of(o));
        return o;
    }

    /** Paying, collecting and cancelling belong to the customer; staff and drivers have their own actions. */
    private void mine(Jwt jwt, String id) {
        if (!orders.get(id).getCustomerId().equals(CurrentUser.of(jwt).id())) {
            throw new NotFoundException("Order not found");
        }
    }

    private List<Order> withRatings(List<Order> list) {
        Map<String, Integer> stars = ratings.starsFor(list.stream().map(Order::getId).toList());
        list.forEach(o -> o.setRating(stars.get(o.getId())));
        return list;
    }

    @GetMapping("/orders/{id}")
    public Order order(@AuthenticationPrincipal Jwt jwt, @PathVariable String id) { return visible(jwt, id); }

    @GetMapping("/orders/{id}/delivery")
    public DeliveryTracking delivery(@AuthenticationPrincipal Jwt jwt, @PathVariable String id) {
        visible(jwt, id);
        return orders.tracking(id);
    }

    @GetMapping("/addresses")
    public List<Address> addresses() { return catalog.addresses(); }

    @PostMapping("/orders/{id}/pickup")
    public Order pickUp(@AuthenticationPrincipal Jwt jwt, @PathVariable String id) {
        mine(jwt, id);
        return orders.pickUp(id);
    }

    @PostMapping("/orders/{id}/cancel")
    public Order cancel(@AuthenticationPrincipal Jwt jwt, @PathVariable String id) {
        mine(jwt, id);
        return orders.cancel(id);
    }

    @GetMapping("/rewards")
    public List<Reward> rewards() { return catalog.rewards(); }

    /** The signed-in user's points. */
    @GetMapping("/loyalty")
    public LoyaltyAccount loyalty(@AuthenticationPrincipal Jwt jwt) { return loyalty.account(CurrentUser.of(jwt).id()); }

    @PostMapping("/loyalty/redeem")
    public LoyaltyAccount redeem(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody RedeemRequest req) {
        Reward reward = catalog.reward(req.rewardId())
                .orElseThrow(() -> new NotFoundException("Reward not found: " + req.rewardId()));
        return loyalty.redeem(CurrentUser.of(jwt).id(), reward);
    }
}
