package com.sumac.orders.model;

import java.util.List;

public record LoyaltyAccount(String customerId, String customerName, int points, int lifetimePoints,
                             String tier, String nextTier, int pointsToNextTier, double tierProgress,
                             List<LoyaltyEntry> history) {}
