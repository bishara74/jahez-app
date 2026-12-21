package com.jahez.api.model;

/**
 * Pickup:   PLACED -> PREPARING -> READY -> PICKED_UP (customer confirms)
 * Delivery: PLACED -> PREPARING -> READY (waiting for a driver) -> OUT_FOR_DELIVERY -> DELIVERED
 */
public enum OrderStatus {
    PLACED, PREPARING, READY, PICKED_UP, OUT_FOR_DELIVERY, DELIVERED, CANCELLED;

    /** The next status the kitchen moves to on its own, or this status if it waits for someone. */
    public OrderStatus next(Fulfillment fulfillment) {
        return switch (this) {
            case PLACED -> PREPARING;
            case PREPARING -> READY;
            default -> this;
        };
    }
}
