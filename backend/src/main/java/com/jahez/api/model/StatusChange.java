package com.jahez.api.model;

import java.time.Instant;

public record StatusChange(OrderStatus status, Instant at) {}
