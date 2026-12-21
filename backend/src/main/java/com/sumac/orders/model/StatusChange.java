package com.sumac.orders.model;

import java.time.Instant;

public record StatusChange(OrderStatus status, Instant at) {}
