package com.sumac.orders.model;

public enum OrderStatus {
    PLACED, PREPARING, READY, PICKED_UP, CANCELLED;

    public OrderStatus next() {
        return switch (this) {
            case PLACED -> PREPARING;
            case PREPARING -> READY;
            default -> this; // READY -> PICKED_UP happens when the customer confirms pickup
        };
    }
}
