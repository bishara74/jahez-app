package com.jahez.api.payments;

import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.stereotype.Component;

import java.math.BigDecimal;
import java.util.UUID;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/**
 * A stand-in card processor for the demo, in the spirit of Stripe's test mode. The app's card form turns the
 * number into a token like "tok_visa_4242" on the device, so card numbers never travel to the API.
 * Cards ending 0002 are declined and 9995 have insufficient funds; everything else is approved.
 */
@Component
@ConditionalOnProperty(name = "jahez.payments.provider", havingValue = "test", matchIfMissing = true)
public class TestCardProvider implements CardProvider {

    private static final Pattern TOKEN = Pattern.compile("tok_([a-z]+)_(\\d{4})");

    @Override public String name() { return "test"; }

    @Override public boolean hostedCheckout() { return false; }

    @Override
    public Charge charge(ChargeRequest request) {
        Matcher m = TOKEN.matcher(request.cardToken() == null ? "" : request.cardToken());
        if (!m.matches()) throw new PaymentException("Add a card to pay by card.");
        String brand = m.group(1);
        String last4 = m.group(2);
        String ref = "test_" + UUID.randomUUID().toString().replace("-", "").substring(0, 16);
        return switch (last4) {
            case "0002" -> Charge.declined(ref, brand, last4, "Your card was declined. Try another card or pay cash.");
            case "9995" -> Charge.declined(ref, brand, last4, "Your card has insufficient funds.");
            default -> Charge.paid(ref, brand, last4);
        };
    }

    @Override
    public Charge verify(String reference) {
        return Charge.paid(reference, null, null);
    }

    @Override
    public void refund(String reference, BigDecimal amount) {
        // Nothing to call: test payments are refunded on the spot.
    }
}
