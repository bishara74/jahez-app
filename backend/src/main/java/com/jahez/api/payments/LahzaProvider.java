package com.jahez.api.payments;

import com.fasterxml.jackson.databind.JsonNode;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;

import java.math.BigDecimal;
import java.util.LinkedHashMap;
import java.util.Map;

/**
 * Lahza (lahza.io), a Palestinian gateway that settles in ILS, JOD or USD. Hosted checkout: we initialize a
 * transaction, the customer pays on Lahza's page, comes back to the app, and we verify by reference.
 * Turn it on with JAHEZ_PAYMENTS_PROVIDER=lahza and LAHZA_SECRET_KEY. Amounts are sent in agorot.
 * API: https://api-docs.lahza.io/api-endpoints/transactions
 */
@Component
@ConditionalOnProperty(name = "jahez.payments.provider", havingValue = "lahza")
public class LahzaProvider implements CardProvider {

    private final RestClient http;

    public LahzaProvider(@Value("${jahez.payments.lahza-secret-key:}") String secretKey,
                         @Value("${jahez.payments.lahza-base-url:https://api.lahza.io}") String baseUrl) {
        if (secretKey == null || secretKey.isBlank()) {
            throw new IllegalStateException("LAHZA_SECRET_KEY is required when the payment provider is lahza");
        }
        this.http = RestClient.builder()
                .baseUrl(baseUrl)
                .defaultHeader("Authorization", "Bearer " + secretKey.trim())
                .defaultHeader("User-Agent", "jahez-api/1.0")
                .build();
    }

    @Override public String name() { return "lahza"; }

    @Override public boolean hostedCheckout() { return true; }

    @Override
    public Charge charge(ChargeRequest r) {
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("amount", agorot(r.amount()));
        body.put("currency", r.currency());
        body.put("email", r.email());
        body.put("reference", r.orderId() + "-" + System.currentTimeMillis());
        body.put("callback_url", r.returnUrl());
        body.put("metadata", "{\"orderId\":\"" + r.orderId() + "\"}");
        JsonNode res;
        try {
            res = post("/transaction/initialize", body);
        } catch (RestClientException e) {
            throw new PaymentException("Card payments are unavailable right now. Try cash.");
        }
        if (res == null) throw new PaymentException("Card payments are unavailable right now. Try cash.");
        JsonNode data = res.path("data");
        if (!res.path("status").asBoolean() || data.path("authorization_url").asText().isEmpty()) {
            throw new PaymentException("Card payments are unavailable right now. Try cash.");
        }
        return new Charge(PaymentStatus.PENDING, data.path("reference").asText(), data.path("authorization_url").asText(),
                null, null, null);
    }

    @Override
    public Charge verify(String reference) {
        JsonNode data;
        try {
            data = http.get().uri("/transaction/verify/{ref}", reference).retrieve().body(JsonNode.class).path("data");
        } catch (RestClientException e) {
            // We don't know how it ended, so the order keeps waiting and the customer can check again.
            return new Charge(PaymentStatus.PENDING, reference, null, null, null, null);
        }
        String status = data.path("status").asText();
        JsonNode auth = data.path("authorization");
        String brand = auth.path("card_type").asText(null);
        String last4 = auth.path("last4").asText(null);
        return switch (status) {
            case "success" -> Charge.paid(reference, brand, last4);
            case "failed", "abandoned", "reversed" -> Charge.declined(reference, brand, last4,
                    "The payment didn't go through.");
            default -> new Charge(PaymentStatus.PENDING, reference, null, brand, last4, null);
        };
    }

    @Override
    public void refund(String reference, BigDecimal amount) {
        post("/refund", Map.of("transaction", reference, "amount", agorot(amount)));
    }

    private JsonNode post(String path, Object body) {
        return http.post().uri(path).contentType(MediaType.APPLICATION_JSON).body(body).retrieve()
                .body(JsonNode.class);
    }

    static String agorot(BigDecimal shekels) {
        return shekels.movePointRight(2).setScale(0, java.math.RoundingMode.HALF_UP).toPlainString();
    }
}
