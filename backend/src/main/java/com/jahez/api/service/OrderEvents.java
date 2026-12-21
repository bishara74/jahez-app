package com.jahez.api.service;

import com.jahez.api.model.GeoPoint;
import com.jahez.api.model.Order;

/** Told about every order change so open apps can update at once instead of polling. */
public interface OrderEvents {

    OrderEvents NONE = new OrderEvents() {
        @Override public void changed(Order order) {}
        @Override public void driverLocation(Order order, GeoPoint point) {}
    };

    /** The order was placed or its status, driver or kitchen hand-off changed. */
    void changed(Order order);

    /** A driver account shared a new position for this delivery. */
    void driverLocation(Order order, GeoPoint point);
}
