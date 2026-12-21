package com.jahez.api;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.test.context.TestPropertySource;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultActions;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;

import java.util.HashMap;
import java.util.Map;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** Paying by test card or cash, declines, and refunds on cancel. */
@SpringBootTest
@AutoConfigureMockMvc
@TestPropertySource(properties = {"jahez.orders.step-seconds=600", "jahez.delivery.drive-seconds=600",
        "jahez.delivery.driver-wait-seconds=600"})
class PaymentFlowTest {

    @Autowired MockMvc mvc;
    @Autowired ObjectMapper json;

    private ResultActions send(MockHttpServletRequestBuilder req, Object body, String token) throws Exception {
        req.contentType(MediaType.APPLICATION_JSON).with(r -> { r.setRemoteAddr(UUID.randomUUID().toString()); return r; });
        if (body != null) req.content(json.writeValueAsString(body));
        if (token != null) req.header("Authorization", "Bearer " + token);
        return mvc.perform(req);
    }

    private JsonNode body(ResultActions r) throws Exception {
        return json.readTree(r.andReturn().getResponse().getContentAsString());
    }

    private String demo(String role) throws Exception {
        return body(send(post("/api/auth/demo"), Map.of("role", role), null)).get("accessToken").asText();
    }

    private ResultActions order(String token, Map<String, Object> payment, int redeem) throws Exception {
        Map<String, Object> req = new HashMap<>(Map.of("branchId", "bjl-old", "fulfillment", "PICKUP",
                "items", new Object[] {Map.of("menuItemId", "tb-falafel", "quantity", 2)}, "redeemPoints", redeem));
        if (payment != null) req.put("payment", payment);
        return send(post("/api/orders"), req, token);
    }

    private int points(String token) throws Exception {
        return body(send(get("/api/loyalty"), null, token)).get("points").asInt();
    }

    @Test
    void aTestCardPaysAndACancelRefundsIt() throws Exception {
        String customer = demo("CUSTOMER");
        JsonNode o = body(order(customer, Map.of("method", "CARD", "cardToken", "tok_visa_4242"), 0)
                .andExpect(status().isCreated()));
        assertThat(o.get("paymentMethod").asText()).isEqualTo("CARD");
        assertThat(o.get("paymentStatus").asText()).isEqualTo("PAID");
        assertThat(o.get("cardLast4").asText()).isEqualTo("4242");
        assertThat(o.has("paymentRef")).isFalse();

        JsonNode cancelled = body(send(post("/api/orders/" + o.get("id").asText() + "/cancel"), null, customer));
        assertThat(cancelled.get("paymentStatus").asText()).isEqualTo("REFUNDED");
    }

    @Test
    void aDeclinedCardPlacesNoOrderAndKeepsThePoints() throws Exception {
        String customer = demo("CUSTOMER");
        int before = points(customer);
        int ordersBefore = body(send(get("/api/orders"), null, customer)).size();
        JsonNode err = body(order(customer, Map.of("method", "CARD", "cardToken", "tok_visa_0002"), 100)
                .andExpect(status().isPaymentRequired()));
        assertThat(err.get("error").asText()).contains("declined");
        assertThat(points(customer)).isEqualTo(before);
        assertThat(body(send(get("/api/orders"), null, customer)).size()).isEqualTo(ordersBefore);
    }

    @Test
    void cashIsDueUntilTheOrderIsCollected() throws Exception {
        String customer = demo("CUSTOMER");
        String staff = demo("STAFF");
        JsonNode o = body(order(customer, null, 0).andExpect(status().isCreated()));
        String id = o.get("id").asText();
        assertThat(o.get("paymentMethod").asText()).isEqualTo("CASH");
        assertThat(o.get("paymentStatus").asText()).isEqualTo("DUE");

        send(post("/api/staff/orders/" + id + "/accept"), Map.of(), staff).andExpect(status().isOk());
        send(post("/api/staff/orders/" + id + "/ready"), Map.of(), staff).andExpect(status().isOk());
        JsonNode done = body(send(post("/api/orders/" + id + "/pickup"), null, customer).andExpect(status().isOk()));
        assertThat(done.get("paymentStatus").asText()).isEqualTo("PAID");
    }
}
