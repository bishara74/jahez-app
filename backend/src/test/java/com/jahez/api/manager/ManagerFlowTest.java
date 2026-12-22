package com.jahez.api.manager;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.test.context.TestPropertySource;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultActions;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;

import java.util.Map;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** The dashboard over HTTP and the real tables: who may see it, and a delivery showing up in it. */
@SpringBootTest
@AutoConfigureMockMvc
@TestPropertySource(properties = {"jahez.orders.step-seconds=600", "jahez.delivery.drive-seconds=600",
        "jahez.delivery.driver-wait-seconds=600"})
class ManagerFlowTest {

    @Autowired MockMvc mvc;
    @Autowired ObjectMapper json;
    @Autowired JdbcClient db;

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

    /** A manager with an account of their own, who sees only real orders. */
    private String realManager() throws Exception {
        String email = UUID.randomUUID() + "@example.com";
        Map<String, String> account = Map.of("name", "Rana", "email", email, "password", "olive-grove-9");
        send(post("/api/auth/register"), account, null).andExpect(status().is2xxSuccessful());
        db.sql("update users set role = 'MANAGER' where email = ?").param(email).update();
        return body(send(post("/api/auth/login"), account, null)).get("accessToken").asText();
    }

    @Test
    void onlyManagersSeeTheNumbers() throws Exception {
        send(get("/api/manager/dashboard"), null, null).andExpect(status().isUnauthorized());
        for (String role : new String[] {"CUSTOMER", "STAFF", "DRIVER"}) {
            send(get("/api/manager/dashboard"), null, demo(role)).andExpect(status().isForbidden());
        }
        String manager = demo("MANAGER");
        send(get("/api/staff/orders"), null, manager).andExpect(status().isOk());
        send(get("/api/driver/jobs"), null, manager).andExpect(status().isForbidden());
        send(get("/api/manager/dashboard?days=12"), null, manager).andExpect(status().isBadRequest());
        send(get("/api/manager/dashboard?days=soon"), null, manager).andExpect(status().isBadRequest());
        send(get("/api/manager/dashboard?branchId=nope"), null, manager).andExpect(status().isBadRequest());
        JsonNode d = body(send(get("/api/manager/dashboard"), null, manager).andExpect(status().isOk()));
        assertThat(d.get("sample").asBoolean()).isTrue();
        assertThat(d.get("daily")).hasSize(28);
        assertThat(d.at("/daily/0/date").asText()).matches("\\d{4}-\\d\\d-\\d\\d");
    }

    @Test
    void aRealManagerSeesADeliveryOnceItArrivesAndNoSampleData() throws Exception {
        String manager = realManager();
        String customer = demo("CUSTOMER");
        String staff = demo("STAFF");
        String driver = demo("DRIVER");
        JsonNode before = body(send(get("/api/manager/dashboard?days=7&branchId=nbl-rafidia"), null, manager));
        assertThat(before.get("sample").asBoolean()).isFalse();

        String id = body(send(post("/api/orders"), Map.of("branchId", "nbl-rafidia", "fulfillment", "DELIVERY",
                "addressId", "home", "items", new Object[] {Map.of("menuItemId", "tb-falafel", "quantity", 2)},
                "redeemPoints", 0), customer).andExpect(status().isCreated())).get("id").asText();
        send(post("/api/staff/orders/" + id + "/accept"), null, staff).andExpect(status().isOk());
        send(post("/api/staff/orders/" + id + "/ready"), null, staff).andExpect(status().isOk());
        send(post("/api/driver/jobs/" + id + "/accept"), null, driver).andExpect(status().isOk());
        send(post("/api/driver/jobs/" + id + "/delivered"), null, driver).andExpect(status().isOk());

        JsonNode after = body(send(get("/api/manager/dashboard?days=7&branchId=nbl-rafidia"), null, manager));
        assertThat(after.at("/totals/sales").asDouble() - before.at("/totals/sales").asDouble()).isEqualTo(52.0);
        assertThat(after.at("/totals/orders").asInt()).isEqualTo(before.at("/totals/orders").asInt() + 1);
        assertThat(after.at("/delivery/count").asInt()).isEqualTo(before.at("/delivery/count").asInt() + 1);
        assertThat(after.get("dishes").findValuesAsText("menuItemId")).contains("tb-falafel");
        assertThat(after.at("/daily/6/orders").asInt()).isPositive();
    }
}
