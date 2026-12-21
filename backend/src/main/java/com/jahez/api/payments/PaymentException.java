package com.jahez.api.payments;

/** A payment couldn't be made (declined card, provider down). Answered as 402 Payment Required. */
public class PaymentException extends RuntimeException {
    public PaymentException(String message) { super(message); }
}
