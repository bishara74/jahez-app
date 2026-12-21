package com.jahez.api.payments;

import java.math.BigDecimal;

/**
 * Takes card payments. The app never sends card numbers here: it sends a token from the provider's own
 * card form (or, for hosted checkouts like Lahza, nothing, and the customer pays on the provider's page).
 */
public interface CardProvider {

    /** Short name stored with each payment, e.g. "test" or "lahza". */
    String name();

    /** True if the customer finishes on the provider's page (the app gets a link to open). */
    boolean hostedCheckout();

    Charge charge(ChargeRequest request);

    /** Asks the provider how a pending charge ended. */
    Charge verify(String reference);

    void refund(String reference, BigDecimal amount);

    record ChargeRequest(String orderId, BigDecimal amount, String currency, String email, String cardToken,
                         String returnUrl) {}

    record Charge(PaymentStatus status, String reference, String redirectUrl, String brand, String last4,
                  String message) {

        static Charge paid(String reference, String brand, String last4) {
            return new Charge(PaymentStatus.PAID, reference, null, brand, last4, null);
        }

        static Charge declined(String reference, String brand, String last4, String message) {
            return new Charge(PaymentStatus.FAILED, reference, null, brand, last4, message);
        }
    }
}
