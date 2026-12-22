package com.jahez.api.manager;

import com.jahez.api.service.BadRequestException;
import com.jahez.api.service.CatalogService;
import com.jahez.api.service.MenuAvailability;
import org.junit.jupiter.api.Test;

import java.math.BigDecimal;
import java.time.Clock;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneOffset;
import java.util.List;
import java.util.Set;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

class DashboardServiceTest {

    /** Noon in Beit Jala. */
    private static final Instant NOW = Instant.parse("2026-12-21T10:00:00Z");

    private final SalesStore store = mock(SalesStore.class);
    private final CatalogService catalog;
    private final DashboardService service;

    DashboardServiceTest() {
        MenuAvailability availability = mock(MenuAvailability.class);
        when(availability.soldOut()).thenReturn(Set.of());
        catalog = new CatalogService(availability);
        service = new DashboardService(store, new SampleSales(catalog), catalog, Clock.fixed(NOW, ZoneOffset.UTC));
    }

    private static Sale sale(String branch, String at, String total, boolean cancelled, int quantity, Sale.Trip trip) {
        return new Sale(branch, Instant.parse(at), new BigDecimal(total), cancelled,
                List.of(new Sale.Dish("tb-falafel", "Falafel Plate", "فلافل", "🧆", quantity, new BigDecimal(total))), trip);
    }

    private static Sale.Trip minutes(int kitchen, int waiting, int driving) {
        return new Sale.Trip(kitchen * 60L, waiting * 60L, driving * 60L);
    }

    @Test
    void addsUpSalesDishesAndDeliveryTimes() {
        when(store.since(any())).thenReturn(List.of(
                sale("bjl-old", "2026-12-21T09:00:00Z", "30", false, 1, minutes(10, 5, 10)),
                sale("bjl-old", "2026-12-20T09:00:00Z", "50.50", false, 2, minutes(20, 5, 20)),
                sale("rmh-center", "2026-12-20T09:00:00Z", "20", false, 1, null),
                sale("bjl-old", "2026-12-20T10:00:00Z", "99", true, 4, null)));
        Dashboard d = service.summary(7, null, false);

        assertThat(d.sample()).isFalse();
        assertThat(d.totals()).isEqualTo(new Dashboard.Totals(new BigDecimal("100.50"), 3, 1));
        assertThat(d.daily()).hasSize(7);
        assertThat(d.daily().get(5)).isEqualTo(new Dashboard.Day(LocalDate.of(2026, 12, 20), new BigDecimal("70.50"), 2));
        assertThat(d.daily().get(0).orders()).isZero();
        assertThat(d.dishes()).singleElement().satisfies(x -> assertThat(x.quantity()).isEqualTo(4));

        assertThat(d.delivery().count()).isEqualTo(2);
        assertThat(d.delivery().average()).isEqualTo(35 * 60);
        assertThat(d.delivery().nineInTen()).isEqualTo(45 * 60);
        assertThat(d.delivery().kitchen() + d.delivery().waiting() + d.delivery().driving())
                .isEqualTo(d.delivery().average());
        assertThat(d.delivery().bands()).extracting(Dashboard.Band::count).containsExactly(0, 1, 0, 1, 0);
        assertThat(d.branches()).extracting(Dashboard.BranchSales::branchId).startsWith("bjl-old", "rmh-center");
    }

    @Test
    void comparesWithTheSamePartOfThePreviousPeriod() {
        when(store.since(any())).thenReturn(List.of(
                sale("bjl-old", "2026-12-14T09:59:00Z", "10", false, 1, null), // a week ago, before noon: counts
                sale("bjl-old", "2026-12-14T15:00:00Z", "77", false, 1, null), // a week ago, later than now: does not
                sale("bjl-old", "2026-12-21T09:00:00Z", "20", false, 1, null)));
        Dashboard d = service.summary(7, null, false);
        assertThat(d.previous().sales()).isEqualByComparingTo("10");
        assertThat(d.totals().sales()).isEqualByComparingTo("20");
    }

    @Test
    void daysStartAtMidnightInPalestine() {
        when(store.since(any())).thenReturn(List.of(
                sale("bjl-old", "2026-12-20T22:30:00Z", "10", false, 1, null))); // half past midnight on the 21st
        assertThat(service.summary(7, null, false).daily().get(6).orders()).isEqualTo(1);
    }

    @Test
    void branchFilterCoversEverything() {
        when(store.since(any())).thenReturn(List.of(
                sale("bjl-old", "2026-12-20T09:00:00Z", "30", false, 1, minutes(10, 5, 10)),
                sale("rmh-center", "2026-12-20T09:00:00Z", "20", false, 1, null)));
        Dashboard d = service.summary(7, "rmh-center", false);
        assertThat(d.totals().orders()).isEqualTo(1);
        assertThat(d.delivery().count()).isZero();
        assertThat(d.branches()).singleElement().satisfies(b -> assertThat(b.branchId()).isEqualTo("rmh-center"));
    }

    @Test
    void refusesOtherPeriodsAndUnknownBranches() {
        assertThatThrownBy(() -> service.summary(365, null, false)).isInstanceOf(BadRequestException.class);
        assertThatThrownBy(() -> service.summary(7, "nope", false)).isInstanceOf(BadRequestException.class);
    }

    @Test
    void sampleHistoryIsSteadyAndRealOrdersCountOnTopWithoutTheirDemoSpeedDelivery() {
        when(store.since(any())).thenReturn(List.of());
        Dashboard before = service.summary(28, null, true);
        assertThat(service.summary(28, null, true)).isEqualTo(before);
        assertThat(before.sample()).isTrue();
        assertThat(before.daily()).allSatisfy(day -> assertThat(day.orders()).isPositive());
        assertThat(before.branches()).hasSize(catalog.branches().size())
                .allSatisfy(b -> assertThat(b.averageDelivery()).isBetween(20 * 60L, 50 * 60L));

        when(store.since(any())).thenReturn(List.of(
                sale("bjl-old", "2026-12-21T09:00:00Z", "30", false, 1, new Sale.Trip(16, 15, 45))));
        Dashboard after = service.summary(28, null, true);
        assertThat(after.totals().sales()).isEqualByComparingTo(before.totals().sales().add(new BigDecimal("30")));
        assertThat(after.delivery()).isEqualTo(before.delivery());
    }
}
