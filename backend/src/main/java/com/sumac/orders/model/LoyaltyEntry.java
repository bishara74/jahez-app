package com.sumac.orders.model;

import java.time.Instant;

/** One line in a customer's points history. points is positive for earned, negative for spent. */
public record LoyaltyEntry(int points, String reasonEn, String reasonAr, Instant at) {}
