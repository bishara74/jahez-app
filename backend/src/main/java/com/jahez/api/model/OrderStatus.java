package com.jahez.api.model;

/**
 * Pickup:   PLACED -> PREPARING -> READY -> PICKED_UP (customer confirms)
 * Delivery: PLACED -> PREPARING -> OUT_FOR_DELIVERY -> DELIVERED (driver arrives)
 */
public enum OrderStatus {
    PLACED, PREPARING, READY, PICKED_UP, OUT_FOR_DELIVERY, DELIVERED, CANCELLED;

    /** The next status the kitchen moves to on its own, or this status if it waits for someone. */
    public OrderStatus next(Fulfillment fulfillment) {
        return switch (this) {
            case PLACED -> PREPARING;
            case PREPARING -> fulfillment == Fulfillment.DELIVERY ? OUT_FOR_DELIVERY : READY;
            default -> this;
        };
    }
}
