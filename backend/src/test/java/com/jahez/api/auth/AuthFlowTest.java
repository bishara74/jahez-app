package com.jahez.api.auth;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultActions;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;

import java.util.Map;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@SpringBootTest
@AutoConfigureMockMvc
class AuthFlowTest {

    @Autowired MockMvc mvc;
    @Autowired ObjectMapper json;
    @MockitoBean GoogleVerifier google;
    @MockitoBean Mailer mailer;

    private static String email() { return "t" + UUID.randomUUID().toString().substring(0, 8) + "@example.com"; }

    private ResultActions send(MockHttpServletRequestBuilder req, Object body, String token) throws Exception {
        req.contentType(MediaType.APPLICATION_JSON).with(r -> { r.setRemoteAddr(UUID.randomUUID().toString()); return r; });
        if (body != null) req.content(json.writeValueAsString(body));
        if (token != null) req.header("Authorization", "Bearer " + token);
        return mvc.perform(req);
    }

    private JsonNode body(ResultActions r) throws Exception {
        return json.readTree(r.andReturn().getResponse().getContentAsString());
    }

    private JsonNode register(String email) throws Exception {
        return body(send(post("/api/auth/register"), Map.of("name", "Sami", "email", email, "password", "olive-tree-42"),
                null).andExpect(status().isCreated()));
    }

    private static String access(JsonNode tokens) { return tokens.get("accessToken").asText(); }

    @Test
    void signUpGivesWelcomePointsAndProtectsPrivateData() throws Exception {
        send(get("/api/loyalty"), null, null).andExpect(status().isUnauthorized());
        send(get("/api/menu"), null, null).andExpect(status().isOk());

        String email = email();
        JsonNode t = register(email.toUpperCase());
        assertThat(t.at("/user/email").asText()).isEqualTo(email);
        assertThat(t.at("/user/role").asText()).isEqualTo("CUSTOMER");
        assertThat(body(send(get("/api/loyalty"), null, access(t)).andExpect(status().isOk())).get("points").asInt())
                .isEqualTo(500);

        send(post("/api/auth/register"), Map.of("name", "Sami", "email", email, "password", "another-pass-1"), null)
                .andExpect(status().isConflict());
        send(post("/api/auth/register"), Map.of("name", "Sami", "email", email(), "password", "short"), null)
                .andExpect(status().isBadRequest());
        send(post("/api/auth/login"), Map.of("email", email, "password", "wrong-password"), null)
                .andExpect(status().isUnauthorized());
        send(post("/api/auth/login"), Map.of("email", " " + email + " ", "password", "olive-tree-42"), null)
                .andExpect(status().isOk());
    }

    @Test
    void customersOnlySeeTheirOwnOrdersButStaffSeeAll() throws Exception {
        String a = access(register(email()));
        String b = access(register(email()));
        JsonNode order = body(send(post("/api/orders"), Map.of("branchId", "bjl-old", "fulfillment", "PICKUP",
                "items", new Object[] {Map.of("menuItemId", "tb-musakhan", "quantity", 1)}, "redeemPoints", 0), a)
                .andExpect(status().isCreated()));
        String id = order.get("id").asText();
        assertThat(order.get("customerId").asText()).startsWith("u-");

        send(get("/api/orders/" + id), null, a).andExpect(status().isOk());
        send(get("/api/orders/" + id), null, b).andExpect(status().isNotFound());
        send(post("/api/orders/" + id + "/cancel"), null, b).andExpect(status().isNotFound());
        assertThat(body(send(get("/api/orders"), null, b)).size()).isZero();

        String staff = access(body(send(post("/api/auth/demo"), Map.of("role", "STAFF"), null)));
        send(get("/api/orders/" + id), null, staff).andExpect(status().isOk());
        send(get("/api/staff/anything"), null, a).andExpect(status().isForbidden());
    }

    @Test
    void refreshTokensRotateAndReuseEndsTheSession() throws Exception {
        JsonNode first = register(email());
        String r1 = first.get("refreshToken").asText();
        JsonNode second = body(send(post("/api/auth/refresh"), Map.of("refreshToken", r1), null)
                .andExpect(status().isOk()));
        String r2 = second.get("refreshToken").asText();
        assertThat(r2).isNotEqualTo(r1);

        // Replaying the old token looks like theft: the whole chain is revoked.
        send(post("/api/auth/refresh"), Map.of("refreshToken", r1), null).andExpect(status().isUnauthorized());
        send(post("/api/auth/refresh"), Map.of("refreshToken", r2), null).andExpect(status().isUnauthorized());
    }

    @Test
    void logOutEverywhereEndsAllSessions() throws Exception {
        String email = email();
        JsonNode phone = register(email);
        JsonNode laptop = body(send(post("/api/auth/login"), Map.of("email", email, "password", "olive-tree-42"), null));
        JsonNode done = body(send(post("/api/auth/logout-all"), null, access(phone)).andExpect(status().isOk()));
        assertThat(done.get("sessionsEnded").asInt()).isEqualTo(2);
        send(post("/api/auth/refresh"), Map.of("refreshToken", laptop.get("refreshToken").asText()), null)
                .andExpect(status().isUnauthorized());
    }

    @Test
    void googleSignInCreatesThenReusesThenLinksAccounts() throws Exception {
        when(google.verify("tok-new")).thenReturn(new GoogleVerifier.Profile("g-1", "Maya@Gmail.com", true, "Maya K"));
        JsonNode first = body(send(post("/api/auth/google"), Map.of("idToken", "tok-new"), null)
                .andExpect(status().isOk()));
        JsonNode again = body(send(post("/api/auth/google"), Map.of("idToken", "tok-new"), null));
        assertThat(again.at("/user/id").asText()).isEqualTo(first.at("/user/id").asText());
        assertThat(first.at("/user/google").asBoolean()).isTrue();
        assertThat(first.at("/user/email").asText()).isEqualTo("maya@gmail.com");

        // A password account with the same verified email gets Google added, not a second account.
        String email = email();
        JsonNode pw = register(email);
        when(google.verify("tok-link")).thenReturn(new GoogleVerifier.Profile("g-2", email, true, "Sami"));
        JsonNode linked = body(send(post("/api/auth/google"), Map.of("idToken", "tok-link"), null));
        assertThat(linked.at("/user/id").asText()).isEqualTo(pw.at("/user/id").asText());
        // Nobody had proved they own that inbox until Google did, so the old password stops working.
        assertThat(linked.at("/user/hasPassword").asBoolean()).isFalse();
    }

    @Test
    void demoCustomerStartsWithHistory() throws Exception {
        JsonNode t = body(send(post("/api/auth/demo"), null, null).andExpect(status().isOk()));
        assertThat(t.at("/user/demo").asBoolean()).isTrue();
        assertThat(body(send(get("/api/loyalty"), null, access(t))).get("points").asInt()).isEqualTo(1700);
    }

    @Test
    void passwordResetWorksOnceAndSignsOutOtherDevices() throws Exception {
        String email = email();
        JsonNode t = register(email);
        send(post("/api/auth/forgot"), Map.of("email", "nobody-" + email), null).andExpect(status().isAccepted());
        send(post("/api/auth/forgot"), Map.of("email", email), null).andExpect(status().isAccepted());
        ArgumentCaptor<String> link = ArgumentCaptor.forClass(String.class);
        verify(mailer).passwordReset(eq(email), anyString(), link.capture());
        String token = link.getValue().substring(link.getValue().indexOf("reset=") + 6);

        send(post("/api/auth/reset"), Map.of("token", token, "password", "new-olive-77"), null)
                .andExpect(status().isOk());
        send(post("/api/auth/reset"), Map.of("token", token, "password", "again-olive-77"), null)
                .andExpect(status().isBadRequest());
        send(post("/api/auth/refresh"), Map.of("refreshToken", t.get("refreshToken").asText()), null)
                .andExpect(status().isUnauthorized());
        send(post("/api/auth/login"), Map.of("email", email, "password", "new-olive-77"), null)
                .andExpect(status().isOk());
    }

    @Test
    void repeatedWrongPasswordsAreSlowedDown() throws Exception {
        String email = email();
        register(email);
        int last = 0;
        for (int i = 0; i < 9; i++) {
            last = send(post("/api/auth/login"), Map.of("email", email, "password", "nope-nope-" + i), null)
                    .andReturn().getResponse().getStatus();
        }
        assertThat(last).isEqualTo(429);
    }
}
