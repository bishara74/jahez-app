package com.jahez.api.web;

import com.jahez.api.auth.CurrentUser;
import com.jahez.api.model.MenuItem;
import com.jahez.api.model.Order;
import com.jahez.api.service.CatalogService;
import com.jahez.api.service.MenuAvailability;
import com.jahez.api.service.NotFoundException;
import com.jahez.api.service.OrderService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

/** Branch staff: the live order board and sold-out switches. STAFF, MANAGER or ADMIN only (see SecurityConfig). */
@Tag(name = "Staff")
@RestController
@RequestMapping("/api/staff")
public class StaffController {

    public record BoardOrder(Order order, String customerName) {}
    public record AvailabilityRequest(boolean soldOut) {}

    private final OrderService orders;
    private final CatalogService catalog;
    private final MenuAvailability availability;

    public StaffController(OrderService orders, CatalogService catalog, MenuAvailability availability) {
        this.orders = orders;
        this.catalog = catalog;
        this.availability = availability;
    }

    @Operation(summary = "Open orders and the last six hours of finished ones")
    @GetMapping("/orders")
    public List<BoardOrder> board() {
        List<Order> list = orders.board();
        Map<String, String> names = orders.customerNames(list);
        return list.stream().map(o -> new BoardOrder(o, names.getOrDefault(o.getCustomerId(), "Guest"))).toList();
    }

    @Operation(summary = "Start preparing a new order")
    @PostMapping("/orders/{id}/accept")
    public Order accept(@PathVariable String id) { return orders.accept(id); }

    @Operation(summary = "Food is ready: pickup waits for the customer, delivery for a driver")
    @PostMapping("/orders/{id}/ready")
    public Order ready(@PathVariable String id) { return orders.markReady(id); }

    @Operation(summary = "Turn down a new order (refunds any points used)")
    @PostMapping("/orders/{id}/reject")
    public Order reject(@PathVariable String id) { return orders.reject(id); }

    @Operation(summary = "Mark a menu item sold out, or back on")
    @PutMapping("/menu/{id}/availability")
    public MenuItem availability(@AuthenticationPrincipal Jwt jwt, @PathVariable String id,
                                 @RequestBody AvailabilityRequest r) {
        catalog.item(id).orElseThrow(() -> new NotFoundException("Menu item not found: " + id));
        availability.set(id, r.soldOut(), CurrentUser.of(jwt).id());
        return catalog.item(id).orElseThrow();
    }
}
