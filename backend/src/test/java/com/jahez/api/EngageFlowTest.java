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

/** Promo codes, ratings and the notification inbox. */
@SpringBootTest
@AutoConfigureMockMvc
@TestPropertySource(properties = {"jahez.orders.step-seconds=600", "jahez.delivery.drive-seconds=600",
        "jahez.delivery.driver-wait-seconds=600"})
class EngageFlowTest {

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

    private ResultActions order(String token, String fulfillment, int qty, String promo) throws Exception {
        Map<String, Object> req = new HashMap<>(Map.of("branchId", "bjl-old", "fulfillment", fulfillment,
                "items", new Object[] {Map.of("menuItemId", "tb-falafel", "quantity", qty)}, "redeemPoints", 0));
        if ("DELIVERY".equals(fulfillment)) req.put("addressId", "home");
        if (promo != null) req.put("promoCode", promo);
        return send(post("/api/orders"), req, token);
    }

    @Test
    void promoCodesFollowTheirRules() throws Exception {
        String customer = demo("CUSTOMER");
        assertThat(body(send(get("/api/promos"), null, null)).size()).isGreaterThanOrEqualTo(3);

        JsonNode small = body(send(post("/api/promos/check"),
                Map.of("code", "beitjala5", "subtotal", 20, "redeemPoints", 0, "fulfillment", "PICKUP"), customer)
                .andExpect(status().isBadRequest()));
        assertThat(small.get("error").asText()).contains("40");

        send(post("/api/promos/check"),
                Map.of("code", "FREEDELIVERY", "subtotal", 30, "redeemPoints", 0, "fulfillment", "PICKUP"), customer)
                .andExpect(status().isBadRequest());

        JsonNode plain = body(order(customer, "PICKUP", 4, null).andExpect(status().isCreated()));
        JsonNode off = body(order(customer, "PICKUP", 4, "BEITJALA5").andExpect(status().isCreated()));
        assertThat(off.get("promoCode").asText()).isEqualTo("BEITJALA5");
        assertThat(off.get("total").decimalValue())
                .isEqualByComparingTo(plain.get("total").decimalValue().subtract(java.math.BigDecimal.valueOf(5)));

        send(post("/api/promos/check"), Map.of("code", "NOPE", "subtotal", 50, "redeemPoints", 0), customer)
                .andExpect(status().isBadRequest());
    }

    @Test
    void aFinishedOrderCanBeRatedOnce() throws Exception {
        String customer = demo("CUSTOMER");
        String staff = demo("STAFF");
        String id = body(order(customer, "PICKUP", 1, null)).get("id").asText();

        send(post("/api/orders/" + id + "/rating"), Map.of("stars", 5), customer).andExpect(status().isBadRequest());

        send(post("/api/staff/orders/" + id + "/accept"), Map.of(), staff).andExpect(status().isOk());
        send(post("/api/staff/orders/" + id + "/ready"), Map.of(), staff).andExpect(status().isOk());
        send(post("/api/orders/" + id + "/pickup"), null, customer).andExpect(status().isOk());

        send(post("/api/orders/" + id + "/rating"), Map.of("stars", 4, "comment", "Crisp!"), customer)
                .andExpect(status().isOk());
        send(post("/api/orders/" + id + "/rating"), Map.of("stars", 5), customer).andExpect(status().isBadRequest());
        send(post("/api/orders/" + id + "/rating"), Map.of("stars", 5), demo("CUSTOMER"))
                .andExpect(status().isNotFound());

        JsonNode mine = body(send(get("/api/orders"), null, customer));
        boolean rated = false;
        for (JsonNode o : mine) if (o.get("id").asText().equals(id)) rated = o.get("rating").asInt() == 4;
        assertThat(rated).isTrue();
        assertThat(body(send(get("/api/ratings"), null, null)).get("tb-falafel").get("count").asInt()).isPositive();
    }

    @Test
    void statusChangesLandInTheInbox() throws Exception {
        String customer = demo("CUSTOMER");
        String staff = demo("STAFF");
        String id = body(order(customer, "PICKUP", 1, null)).get("id").asText();
        send(post("/api/staff/orders/" + id + "/accept"), Map.of(), staff).andExpect(status().isOk());
        send(post("/api/staff/orders/" + id + "/ready"), Map.of(), staff).andExpect(status().isOk());

        JsonNode inbox = body(send(get("/api/notifications"), null, customer).andExpect(status().isOk()));
        assertThat(inbox.size()).isGreaterThanOrEqualTo(2);
        assertThat(inbox.toString()).contains(id);
        assertThat(inbox.get(0).get("read").asBoolean()).isFalse();

        send(post("/api/notifications/read"), null, customer).andExpect(status().isOk());
        for (JsonNode n : body(send(get("/api/notifications"), null, customer))) assertThat(n.get("read").asBoolean()).isTrue();
        send(get("/api/notifications"), null, null).andExpect(status().isUnauthorized());
    }
}
