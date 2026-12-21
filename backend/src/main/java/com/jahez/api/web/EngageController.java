package com.jahez.api.web;

import com.jahez.api.auth.CurrentUser;
import com.jahez.api.engage.NotificationService;
import com.jahez.api.engage.PromoService;
import com.jahez.api.engage.RatingService;
import com.jahez.api.model.Fulfillment;
import com.jahez.api.model.Order;
import com.jahez.api.service.OrderService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.*;

import java.math.BigDecimal;
import java.util.List;
import java.util.Map;

/** Ratings, promo codes and the notification inbox. */
@RestController
@RequestMapping("/api")
public class EngageController {

    public record RateRequest(@Min(1) @Max(5) int stars, String comment) {}

    public record PromoCheck(@NotBlank String code, @NotNull BigDecimal subtotal, @Min(0) int redeemPoints,
                             Fulfillment fulfillment) {}

    private final OrderService orders;
    private final RatingService ratings;
    private final PromoService promos;
    private final NotificationService inbox;

    public EngageController(OrderService orders, RatingService ratings, PromoService promos, NotificationService inbox) {
        this.orders = orders;
        this.ratings = ratings;
        this.promos = promos;
        this.inbox = inbox;
    }

    @PostMapping("/orders/{id}/rating")
    public Map<String, Object> rate(@AuthenticationPrincipal Jwt jwt, @PathVariable String id,
                                    @Valid @RequestBody RateRequest req) {
        CurrentUser me = CurrentUser.of(jwt);
        Order o = orders.get(id);
        if (!o.getCustomerId().equals(me.id())) throw new com.jahez.api.service.NotFoundException("Order not found");
        ratings.rate(o, me.id(), req.stars(), req.comment());
        return Map.of("orderId", id, "stars", req.stars());
    }

    /** Average stars per dish. */
    @GetMapping("/ratings")
    public Map<String, RatingService.ItemRating> itemRatings() { return ratings.items(); }

    @GetMapping("/promos")
    public List<PromoService.Offer> offers() { return promos.offers(); }

    /** Preview a code on the current basket; the order is checked again when placed. */
    @PostMapping("/promos/check")
    public PromoService.Quote check(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody PromoCheck req) {
        Fulfillment f = req.fulfillment() == null ? Fulfillment.PICKUP : req.fulfillment();
        BigDecimal food = req.subtotal().subtract(BigDecimal.valueOf(req.redeemPoints() / 100))
                .max(BigDecimal.ZERO);
        return promos.quote(CurrentUser.of(jwt).id(), req.code(), req.subtotal(), food, f,
                f == Fulfillment.DELIVERY ? OrderService.DELIVERY_FEE : BigDecimal.ZERO);
    }

    @GetMapping("/notifications")
    public List<NotificationService.Notification> notifications(@AuthenticationPrincipal Jwt jwt) {
        return inbox.forUser(CurrentUser.of(jwt).id());
    }

    @PostMapping("/notifications/read")
    public Map<String, Boolean> markRead(@AuthenticationPrincipal Jwt jwt) {
        inbox.markAllRead(CurrentUser.of(jwt).id());
        return Map.of("ok", true);
    }
}
