package com.jahez.api;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.jahez.api.auth.GoogleVerifier;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.test.context.TestPropertySource;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultActions;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;

import java.util.Collections;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** The corners found while testing the whole app end to end: each of these once went wrong. */
@SpringBootTest
@AutoConfigureMockMvc
@TestPropertySource(properties = {"jahez.orders.step-seconds=600", "jahez.delivery.drive-seconds=600",
        "jahez.delivery.driver-wait-seconds=600"})
class ApiEdgeCasesTest {

    @Autowired MockMvc mvc;
    @Autowired ObjectMapper json;
    @MockitoBean GoogleVerifier google;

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

    private ResultActions order(String token, Map<String, Object> changes) throws Exception {
        Map<String, Object> req = new HashMap<>(Map.of("branchId", "bjl-old", "fulfillment", "PICKUP",
                "items", List.of(Map.of("menuItemId", "tb-falafel", "quantity", 1)), "redeemPoints", 0));
        req.putAll(changes);
        return send(post("/api/orders"), req, token);
    }

    private JsonNode loyalty(String token) throws Exception {
        return body(send(get("/api/loyalty"), null, token));
    }

    private static String email() { return "e" + UUID.randomUUID().toString().substring(0, 8) + "@example.com"; }

    @Test
    void refundedPointsDontCountTowardsTheTier() throws Exception {
        String customer = demo("CUSTOMER");
        JsonNode before = loyalty(customer);

        String id = body(order(customer, Map.of("redeemPoints", 1000)).andExpect(status().isCreated())).get("id").asText();
        send(post("/api/orders/" + id + "/cancel"), null, customer).andExpect(status().isOk());
        order(customer, Map.of("redeemPoints", 1000, "payment", Map.of("method", "CARD", "cardToken", "tok_visa_0002")))
                .andExpect(status().isPaymentRequired());

        JsonNode after = loyalty(customer);
        assertThat(after.get("points").asInt()).isEqualTo(before.get("points").asInt());
        assertThat(after.get("lifetimePoints").asInt()).isEqualTo(before.get("lifetimePoints").asInt());
        assertThat(after.get("tier").asText()).isEqualTo("SILVER");
    }

    @Test
    void onlyTheCustomerCanCancelOrCollectTheirOrder() throws Exception {
        String customer = demo("CUSTOMER");
        String staff = demo("STAFF");
        String driver = demo("DRIVER");
        String id = body(order(customer, Map.of())).get("id").asText();
        for (String other : List.of(staff, driver, demo("CUSTOMER"))) {
            send(post("/api/orders/" + id + "/cancel"), null, other).andExpect(status().isNotFound());
            send(post("/api/orders/" + id + "/payment"), null, other).andExpect(status().isNotFound());
        }
        send(post("/api/staff/orders/" + id + "/accept"), null, staff).andExpect(status().isOk());
        send(post("/api/staff/orders/" + id + "/ready"), null, staff).andExpect(status().isOk());
        send(post("/api/orders/" + id + "/pickup"), null, driver).andExpect(status().isNotFound());
        send(post("/api/orders/" + id + "/pickup"), null, customer).andExpect(status().isOk());
    }

    @Test
    void aNewOrderCantBeCancelledOnceTheKitchenStarted() throws Exception {
        String customer = demo("CUSTOMER");
        String id = body(order(customer, Map.of())).get("id").asText();
        send(post("/api/staff/orders/" + id + "/accept"), null, demo("STAFF")).andExpect(status().isOk());
        send(post("/api/orders/" + id + "/cancel"), null, customer).andExpect(status().isBadRequest());
    }

    @Test
    void picksSkipSoldOutDishesEvenOnesPickedEarlier() throws Exception {
        String customer = demo("CUSTOMER");
        String staff = demo("STAFF");
        assertThat(body(send(get("/api/ai/picks?hour=8"), null, customer)).toString()).contains("zt-qahwa");
        send(put("/api/staff/menu/zt-qahwa/availability"), Map.of("soldOut", true), staff).andExpect(status().isOk());
        try {
            for (String who : List.of(customer, demo("CUSTOMER"))) {
                JsonNode picks = body(send(get("/api/ai/picks?hour=8"), null, who));
                assertThat(picks.toString()).doesNotContain("zt-qahwa");
                assertThat(picks.get("items").size()).isEqualTo(3);
            }
        } finally {
            send(put("/api/staff/menu/zt-qahwa/availability"), Map.of("soldOut", false), staff).andExpect(status().isOk());
        }
    }

    @Test
    void badInputIsAnswered400NotA500() throws Exception {
        String customer = demo("CUSTOMER");
        order(customer, Map.of("items", Collections.singletonList(null))).andExpect(status().isBadRequest());
        order(customer, Map.of("items", List.of())).andExpect(status().isBadRequest());
        order(customer, Map.of("items", List.of(Map.of("menuItemId", "tb-falafel", "quantity", 21))))
                .andExpect(status().isBadRequest());
        order(customer, Map.of("branchId", "nowhere")).andExpect(status().isBadRequest());
        order(customer, Map.of("fulfillment", "DELIVERY")).andExpect(status().isBadRequest());
        order(customer, Map.of("fulfillment", "DRONE")).andExpect(status().isBadRequest());

        send(post("/api/auth/register"), Map.of("name", "Sami", "email", "a".repeat(300) + "@example.com",
                "password", "olive-tree-42"), null).andExpect(status().isBadRequest());
        // BCrypt reads at most 72 bytes, and an Arabic letter takes two.
        send(post("/api/auth/register"), Map.of("name", "Sami", "email", email(), "password", "p".repeat(73)), null)
                .andExpect(status().isBadRequest());
        send(post("/api/auth/register"), Map.of("name", "Sami", "email", email(), "password", "ز".repeat(40)), null)
                .andExpect(status().isBadRequest());
    }

    @Test
    void aPromoNeverTurnsIntoASurcharge() throws Exception {
        JsonNode q = body(send(post("/api/promos/check"), Map.of("code", "AHLAN15", "subtotal", 10, "redeemPoints", 5000),
                demo("CUSTOMER")).andExpect(status().isOk()));
        assertThat(q.get("discount").asDouble()).isZero();
    }

    @Test
    void promosAreLimitedPerCustomerAndComeBackAfterACancel() throws Exception {
        String customer = demo("CUSTOMER");
        String id = body(order(customer, Map.of("promoCode", "AHLAN15")).andExpect(status().isCreated())).get("id").asText();
        order(customer, Map.of("promoCode", "AHLAN15")).andExpect(status().isBadRequest());
        send(post("/api/orders/" + id + "/cancel"), null, customer).andExpect(status().isOk());

        Map<String, Object> delivery = Map.of("promoCode", "FREEDELIVERY", "fulfillment", "DELIVERY", "addressId", "home");
        JsonNode first = body(order(customer, delivery).andExpect(status().isCreated()));
        assertThat(first.get("total").asDouble()).isEqualTo(22);
        assertThat(first.get("pointsEarned").asInt()).isEqualTo(220);
        order(customer, delivery).andExpect(status().isCreated());
        order(customer, delivery).andExpect(status().isBadRequest());
    }

    @Test
    void rewardsNeedEnoughPoints() throws Exception {
        String customer = demo("CUSTOMER"); // 1,700 points
        send(post("/api/loyalty/redeem"), Map.of("rewardId", "rw-meal"), customer).andExpect(status().isBadRequest());
        send(post("/api/loyalty/redeem"), Map.of("rewardId", "nope"), customer).andExpect(status().isNotFound());
        JsonNode after = body(send(post("/api/loyalty/redeem"), Map.of("rewardId", "rw-coffee"), customer)
                .andExpect(status().isOk()));
        assertThat(after.get("points").asInt()).isEqualTo(1300);
        assertThat(after.at("/history/0/points").asInt()).isEqualTo(-400);
    }

    @Test
    void googleLinkLocksOutWhoeverRegisteredTheEmailWithoutOwningIt() throws Exception {
        String victim = email();
        JsonNode squatter = body(send(post("/api/auth/register"),
                Map.of("name", "Squatter", "email", victim, "password", "olive-tree-42"), null));
        when(google.verify("real-owner")).thenReturn(new GoogleVerifier.Profile("g-" + victim, victim, true, "Owner"));
        JsonNode owner = body(send(post("/api/auth/google"), Map.of("idToken", "real-owner"), null).andExpect(status().isOk()));
        assertThat(owner.at("/user/hasPassword").asBoolean()).isFalse();

        send(post("/api/auth/login"), Map.of("email", victim, "password", "olive-tree-42"), null)
                .andExpect(status().isUnauthorized());
        send(post("/api/auth/refresh"), Map.of("refreshToken", squatter.get("refreshToken").asText()), null)
                .andExpect(status().isUnauthorized());
    }

    @Test
    void profileNameAndPasswordCanBeChanged() throws Exception {
        String email = email();
        String token = body(send(post("/api/auth/register"),
                Map.of("name", "Sami", "email", email, "password", "olive-tree-42"), null)).get("accessToken").asText();
        assertThat(body(send(patch("/api/me"), Map.of("name", "  Sami   Odeh "), token)).get("name").asText())
                .isEqualTo("Sami Odeh");
        assertThat(loyalty(token).get("customerName").asText()).isEqualTo("Sami Odeh");
        send(patch("/api/me"), Map.of("name", " "), token).andExpect(status().isBadRequest());

        send(post("/api/me/password"), Map.of("currentPassword", "wrong", "newPassword", "fig-tree-42"), token)
                .andExpect(status().isUnauthorized());
        send(post("/api/me/password"), Map.of("currentPassword", "olive-tree-42", "newPassword", "fig-tree-42"), token)
                .andExpect(status().isOk());
        send(post("/api/auth/login"), Map.of("email", email, "password", "olive-tree-42"), null)
                .andExpect(status().isUnauthorized());
        send(post("/api/auth/login"), Map.of("email", email, "password", "fig-tree-42"), null).andExpect(status().isOk());
        send(post("/api/me/password"), Map.of("newPassword", "fig-tree-42"), demo("CUSTOMER"))
                .andExpect(status().isBadRequest());
    }

    @Test
    void publicPagesAnswerWithoutSigningIn() throws Exception {
        for (String path : List.of("/api/health", "/api/brands", "/api/menu", "/api/branches", "/api/addresses",
                "/api/rewards", "/api/ratings", "/api/promos", "/api/ai", "/api/auth/config", "/v3/api-docs")) {
            send(get(path), null, null).andExpect(status().isOk());
        }
        assertThat(body(send(get("/api/menu?brandId=thalj"), null, null))).allMatch(
                m -> m.get("brandId").asText().equals("thalj"));
        send(get("/api/menu/nope"), null, null).andExpect(status().isNotFound());
        for (String path : List.of("/api/orders", "/api/loyalty", "/api/notifications", "/api/me", "/api/ai/picks",
                "/api/staff/orders", "/api/driver/jobs")) {
            send(get(path), null, null).andExpect(status().isUnauthorized());
        }
    }

    @Test
    void aFakeForwardedAddressDoesntDodgeTheLimits() throws Exception {
        int last = 0;
        for (int i = 0; i < 6; i++) {
            // On Render, Cloudflare sets CF-Connecting-IP itself; X-Forwarded-For starts with whatever the caller sent.
            last = mvc.perform(post("/api/auth/forgot").contentType(MediaType.APPLICATION_JSON)
                            .header("CF-Connecting-IP", "198.51.100.7").header("X-Forwarded-For", "10.0.0." + i)
                            .content("{\"email\":\"" + email() + "\"}"))
                    .andReturn().getResponse().getStatus();
        }
        assertThat(last).isEqualTo(429);
    }
}
