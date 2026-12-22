package com.jahez.api.manager;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;

/** The parts of an order the dashboard adds up. The trip is set once a delivery has arrived. */
record Sale(String branchId, Instant placedAt, BigDecimal total, boolean cancelled, List<Dish> dishes, Trip trip) {

    /** One line of the order; the amount is before discounts. */
    record Dish(String menuItemId, String nameEn, String nameAr, String emoji, int quantity, BigDecimal amount) {}

    /** Seconds from order to food ready, ready to driver leaving, and leaving to the door. */
    record Trip(long kitchen, long waiting, long driving) {
        long total() { return kitchen + waiting + driving; }
    }
}
