package com.jahez.api.manager;

import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;
import java.util.List;

/**
 * What a manager sees for one period and one branch (or all of them). "Previous" is the same number of days just
 * before, up to the same time of day, so a half-finished today is compared with a half-finished day.
 *
 * @param sample the figures include made-up trading history (demo managers only)
 */
public record Dashboard(int days, LocalDate from, LocalDate to, Instant asOf, boolean sample, Totals totals,
                        Totals previous, List<Day> daily, List<DishSales> dishes, Delivery delivery,
                        Delivery previousDelivery, List<BranchSales> branches) {

    /** Sales are what customers pay after discounts, delivery included. Cancelled orders only count as cancelled. */
    public record Totals(BigDecimal sales, int orders, int cancelled) {}

    public record Day(LocalDate date, BigDecimal sales, int orders) {}

    /** Sales of one dish, before order-level discounts. */
    public record DishSales(String menuItemId, String nameEn, String nameAr, String emoji, int quantity,
                            BigDecimal sales) {}

    /**
     * Arrived deliveries, in seconds. The three stages are averages that add up to the average total.
     *
     * @param nineInTen nine in ten deliveries arrived within this time
     */
    public record Delivery(int count, long average, long nineInTen, long kitchen, long waiting, long driving,
                           List<Band> bands) {}

    /** Deliveries that took from this many minutes up to (not including) that many; the last band has no end. */
    public record Band(int fromMinutes, Integer toMinutes, int count) {}

    public record BranchSales(String branchId, BigDecimal sales, int orders, long averageDelivery) {}
}
