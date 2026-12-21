package com.jahez.api.model;

import java.util.List;

/**
 * Live view of a delivery. position is where the driver is now; progress runs 0..1 along route.
 * etaSeconds counts down the kitchen time left plus the drive. street is the street the driver
 * is on, when the route was traced from real map data (null for generated routes). update is the
 * one-line live message for the customer (AI-written when an AI key is set).
 */
public record DeliveryTracking(String orderId, OrderStatus status, Driver driver, GeoPoint origin,
                               GeoPoint destination, List<GeoPoint> route, GeoPoint position,
                               double heading, double progress, long etaSeconds, StreetName street,
                               Bilingual update) {}
