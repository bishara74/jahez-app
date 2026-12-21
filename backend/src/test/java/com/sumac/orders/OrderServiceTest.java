package com.sumac.orders;

import com.sumac.orders.model.Order;
import com.sumac.orders.model.OrderStatus;
import com.sumac.orders.service.BadRequestException;
import com.sumac.orders.service.CatalogService;
import com.sumac.orders.service.LoyaltyService;
import com.sumac.orders.service.OrderService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.test.context.TestPropertySource;

import java.math.BigDecimal;
import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

@SpringBootTest
@TestPropertySource(properties = "sumac.orders.step-seconds=0")
class OrderServiceTest {

    @Autowired OrderService orders;
    @Autowired LoyaltyService loyalty;
    @Autowired CatalogService catalog;

    @Test
    void placesOrderAndComputesTotals() {
        Order o = orders.place("t1", "rmh-center",
                List.of(new OrderService.LineRequest("tb-musakhan", 2), new OrderService.LineRequest("zt-qahwa", 1)), 0);
        assertThat(o.getSubtotal()).isEqualByComparingTo(new BigDecimal("65"));
        assertThat(o.getTotal()).isEqualByComparingTo(new BigDecimal("65"));
        assertThat(o.getPointsEarned()).isEqualTo(650);
        assertThat(o.getStatus()).isEqualTo(OrderStatus.PLACED);
    }

    @Test
    void redeemingPointsDiscountsAndDeductsBalance() {
        int before = loyalty.balance(LoyaltyService.DEMO_CUSTOMER);
        Order o = orders.place(LoyaltyService.DEMO_CUSTOMER, "rmh-center",
                List.of(new OrderService.LineRequest("th-knafeh", 1)), 500);
        assertThat(o.getDiscount()).isEqualByComparingTo("5");
        assertThat(o.getTotal()).isEqualByComparingTo("13");
        assertThat(loyalty.balance(LoyaltyService.DEMO_CUSTOMER)).isEqualTo(before - 500);
    }

    @Test
    void advancesToReadyThenPickupEarnsPoints() {
        Order o = orders.place("t2", "bth-old", List.of(new OrderService.LineRequest("zt-latte", 1)), 0);
        assertThatThrownBy(() -> orders.pickUp(o.getId())).isInstanceOf(BadRequestException.class);
        orders.advance();
        assertThat(o.getStatus()).isEqualTo(OrderStatus.PREPARING);
        orders.advance();
        assertThat(o.getStatus()).isEqualTo(OrderStatus.READY);
        orders.pickUp(o.getId());
        assertThat(o.getStatus()).isEqualTo(OrderStatus.PICKED_UP);
        assertThat(loyalty.balance("t2")).isEqualTo(160);
    }

    @Test
    void rejectsUnknownItemsAndOddPointAmounts() {
        assertThatThrownBy(() -> orders.place("t3", "rmh-center",
                List.of(new OrderService.LineRequest("nope", 1)), 0)).isInstanceOf(BadRequestException.class);
        assertThatThrownBy(() -> orders.place("t3", "rmh-center",
                List.of(new OrderService.LineRequest("zt-mint", 1)), 150)).isInstanceOf(BadRequestException.class);
    }

    @Test
    void tiersFollowLifetimePoints() {
        var acct = loyalty.account(LoyaltyService.DEMO_CUSTOMER);
        assertThat(acct.tier()).isEqualTo("SILVER");
        assertThat(acct.nextTier()).isEqualTo("GOLD");
        assertThat(catalog.rewards()).isNotEmpty();
    }
}
