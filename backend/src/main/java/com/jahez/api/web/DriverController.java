package com.jahez.api.web;

import com.jahez.api.auth.CurrentUser;
import com.jahez.api.model.GeoPoint;
import com.jahez.api.model.Order;
import com.jahez.api.service.OrderService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/** Drivers: take ready deliveries, share location, confirm the drop-off. DRIVER or ADMIN only. */
@Tag(name = "Drivers")
@RestController
@RequestMapping("/api/driver")
public class DriverController {

    public record LocationRequest(double lat, double lng) {}

    private final OrderService orders;

    public DriverController(OrderService orders) {
        this.orders = orders;
    }

    @Operation(summary = "Deliveries waiting for a driver, and the ones you're on")
    @GetMapping("/jobs")
    public List<Order> jobs(@AuthenticationPrincipal Jwt jwt) {
        return orders.driverJobs(CurrentUser.of(jwt).id());
    }

    @Operation(summary = "Take a ready delivery")
    @PostMapping("/jobs/{id}/accept")
    public Order accept(@AuthenticationPrincipal Jwt jwt, @PathVariable String id) {
        CurrentUser me = CurrentUser.of(jwt);
        return orders.acceptDelivery(id, me.id(), me.name());
    }

    @Operation(summary = "Share your current location with the customer")
    @PostMapping("/jobs/{id}/location")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void location(@AuthenticationPrincipal Jwt jwt, @PathVariable String id, @RequestBody LocationRequest r) {
        if (Math.abs(r.lat()) > 90 || Math.abs(r.lng()) > 180) throw new com.jahez.api.service.BadRequestException("Bad location");
        orders.shareLocation(id, CurrentUser.of(jwt).id(), new GeoPoint(r.lat(), r.lng()));
    }

    @Operation(summary = "Confirm the order was handed over")
    @PostMapping("/jobs/{id}/delivered")
    public Order delivered(@AuthenticationPrincipal Jwt jwt, @PathVariable String id) {
        return orders.markDelivered(id, CurrentUser.of(jwt).id());
    }
}
