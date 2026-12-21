package com.jahez.api;

import com.jahez.api.model.Fulfillment;
import com.jahez.api.model.Order;
import com.jahez.api.model.OrderStatus;
import com.jahez.api.service.BadRequestException;
import com.jahez.api.service.CatalogService;
import com.jahez.api.service.LoyaltyService;
import com.jahez.api.service.OrderService;
import com.jahez.api.service.RouteService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.test.context.TestPropertySource;

import java.math.BigDecimal;
import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

@SpringBootTest
@TestPropertySource(properties = {"jahez.orders.step-seconds=0", "jahez.delivery.drive-seconds=0",
        "jahez.delivery.driver-wait-seconds=0"})
class OrderServiceTest {

    @Autowired OrderService orders;
    @Autowired LoyaltyService loyalty;
    @Autowired CatalogService catalog;

    @Test
    void placesOrderAndComputesTotals() {
        Order o = orders.place("t1", "rmh-center", Fulfillment.PICKUP, null,
                List.of(new OrderService.LineRequest("tb-musakhan", 2), new OrderService.LineRequest("zt-qahwa", 1)), 0);
        assertThat(o.getSubtotal()).isEqualByComparingTo(new BigDecimal("65"));
        assertThat(o.getTotal()).isEqualByComparingTo(new BigDecimal("65"));
        assertThat(o.getPointsEarned()).isEqualTo(650);
        assertThat(orders.get(o.getId()).getStatus()).isEqualTo(OrderStatus.PLACED);
    }

    @Test
    void redeemingPointsDiscountsAndDeductsBalance() {
        int before = loyalty.balance(LoyaltyService.DEMO_CUSTOMER);
        Order o = orders.place(LoyaltyService.DEMO_CUSTOMER, "rmh-center", Fulfillment.PICKUP, null,
                List.of(new OrderService.LineRequest("th-knafeh", 1)), 500);
        assertThat(o.getDiscount()).isEqualByComparingTo("5");
        assertThat(o.getTotal()).isEqualByComparingTo("13");
        assertThat(loyalty.balance(LoyaltyService.DEMO_CUSTOMER)).isEqualTo(before - 500);
    }

    @Test
    void advancesToReadyThenPickupEarnsPoints() {
        Order o = orders.place("t2", "bth-old", Fulfillment.PICKUP, null, List.of(new OrderService.LineRequest("zt-latte", 1)), 0);
        assertThatThrownBy(() -> orders.pickUp(o.getId())).isInstanceOf(BadRequestException.class);
        orders.advance();
        assertThat(orders.get(o.getId()).getStatus()).isEqualTo(OrderStatus.PREPARING);
        orders.advance();
        assertThat(orders.get(o.getId()).getStatus()).isEqualTo(OrderStatus.READY);
        orders.pickUp(o.getId());
        assertThat(orders.get(o.getId()).getStatus()).isEqualTo(OrderStatus.PICKED_UP);
        assertThat(loyalty.balance("t2")).isEqualTo(160);
    }

    @Test
    void rejectsUnknownItemsAndOddPointAmounts() {
        assertThatThrownBy(() -> orders.place("t3", "rmh-center", Fulfillment.PICKUP, null,
                List.of(new OrderService.LineRequest("nope", 1)), 0)).isInstanceOf(BadRequestException.class);
        assertThatThrownBy(() -> orders.place("t3", "rmh-center", Fulfillment.PICKUP, null,
                List.of(new OrderService.LineRequest("zt-mint", 1)), 150)).isInstanceOf(BadRequestException.class);
    }

    @Test
    void tiersFollowLifetimePoints() {
        var acct = loyalty.account(LoyaltyService.DEMO_CUSTOMER);
        assertThat(acct.tier()).isEqualTo("SILVER");
        assertThat(acct.nextTier()).isEqualTo("GOLD");
        assertThat(catalog.rewards()).isNotEmpty();
    }

    @Test
    void deliveryOrderGoesOutWithDriverAndArrives() {
        Order o = orders.place("t4", "rmh-center", Fulfillment.DELIVERY, "home",
                List.of(new OrderService.LineRequest("tb-falafel", 1)), 0);
        assertThat(o.getDeliveryFee()).isEqualByComparingTo("8");
        assertThat(o.getTotal()).isEqualByComparingTo("30");
        assertThat(o.getPointsEarned()).isEqualTo(220); // no points on the delivery fee

        var before = orders.tracking(o.getId());
        assertThat(before.progress()).isZero();
        assertThat(before.position()).isEqualTo(before.origin());
        assertThat(before.route().size()).isGreaterThan(10);
        assertThat(before.route().get(before.route().size() - 1)).isEqualTo(before.destination());

        orders.advance(); // PREPARING
        orders.advance(); // READY, waiting for a driver
        assertThat(orders.get(o.getId()).getStatus()).isEqualTo(OrderStatus.READY);
        orders.advance(); // nobody took it: the simulated driver sets off
        assertThat(orders.get(o.getId()).getStatus()).isEqualTo(OrderStatus.OUT_FOR_DELIVERY);
        var onTheWay = orders.tracking(o.getId());
        assertThat(onTheWay.update().en()).startsWith(onTheWay.driver().nameEn());
        orders.advance(); // drive-seconds=0 -> DELIVERED
        assertThat(orders.get(o.getId()).getStatus()).isEqualTo(OrderStatus.DELIVERED);
        assertThat(orders.tracking(o.getId()).progress()).isEqualTo(1.0);
        assertThat(loyalty.balance("t4")).isEqualTo(220);
        assertThatThrownBy(() -> orders.pickUp(o.getId())).isInstanceOf(BadRequestException.class);
    }

    @Test
    void beitJalaDeliveryFollowsRealStreets() {
        Order o = orders.place("t6", "bjl-old", Fulfillment.DELIVERY, "family",
                List.of(new OrderService.LineRequest("tb-falafel", 1)), 0);
        var t = orders.tracking(o.getId());
        assertThat(t.route().size()).isGreaterThan(50);
        assertThat(t.route().get(0)).isEqualTo(t.origin());
        assertThat(t.route().get(t.route().size() - 1)).isEqualTo(t.destination());
        assertThat(t.street().en()).isEqualTo("Old Town lanes");
        assertThat(t.update()).isNull(); // still in the kitchen
        var routes = new RouteService();
        assertThat(routes.street("bjl-old", "family", 0.2).en()).isEqualTo("Virgin Mary Street");
        assertThat(routes.street("bjl-old", "family", 0.9).ar()).isEqualTo("طريق طاليثا قومي");
        assertThat(routes.street("rmh-center", "family", 0.5)).isNull();
    }

    @Test
    void deliveryNeedsAnAddress() {
        assertThatThrownBy(() -> orders.place("t5", "rmh-center", Fulfillment.DELIVERY, null,
                List.of(new OrderService.LineRequest("zt-mint", 1)), 0)).isInstanceOf(BadRequestException.class);
    }

    @Test
    void routeHelperInterpolatesAlongPath() {
        var route = new RouteService().route(new com.jahez.api.model.GeoPoint(31.90, 35.20),
                new com.jahez.api.model.GeoPoint(31.91, 35.21), 7);
        assertThat(RouteService.along(route, 0).point()).isEqualTo(route.get(0));
        assertThat(RouteService.along(route, 1).point().lat()).isCloseTo(31.91, org.assertj.core.data.Offset.offset(1e-9));
    }
}
