package com.jahez.api.payments;

/**
 * PENDING: waiting for the customer to finish on the provider's page. PAID: money taken.
 * DUE: cash to collect at pickup or on delivery. REFUNDED: card money given back.
 * VOID: cancelled before any money moved. FAILED: the card was declined.
 */
public enum PaymentStatus { PENDING, PAID, DUE, REFUNDED, VOID, FAILED }
