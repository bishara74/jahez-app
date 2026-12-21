package com.jahez.api.auth;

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

import java.util.Map;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** Staff run the kitchen by hand and a driver account delivers, with the timers far away. */
@SpringBootTest
@AutoConfigureMockMvc
@TestPropertySource(properties = {"jahez.orders.step-seconds=600", "jahez.delivery.drive-seconds=600",
        "jahez.delivery.driver-wait-seconds=600"})
class StaffDriverFlowTest {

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

    private ResultActions order(String token, String item) throws Exception {
        return send(post("/api/orders"), Map.of("branchId", "bjl-old", "fulfillment", "DELIVERY", "addressId", "home",
                "items", new Object[] {Map.of("menuItemId", item, "quantity", 1)}, "redeemPoints", 0), token);
    }

    @Test
    void staffCookAndADriverDelivers() throws Exception {
        String customer = demo("CUSTOMER");
        String staff = demo("STAFF");
        String driver = demo("DRIVER");
        String other = demo("DRIVER");
        int before = body(send(get("/api/loyalty"), null, customer)).get("points").asInt();

        String id = body(order(customer, "tb-falafel").andExpect(status().isCreated())).get("id").asText();
        JsonNode board = body(send(get("/api/staff/orders"), null, staff).andExpect(status().isOk()));
        JsonNode row = null;
        for (JsonNode n : board) if (n.at("/order/id").asText().equals(id)) row = n;
        assertThat(row).isNotNull();
        assertThat(row.get("customerName").asText()).isEqualTo("Layla");

        send(post("/api/staff/orders/" + id + "/ready"), null, staff).andExpect(status().isBadRequest());
        send(post("/api/staff/orders/" + id + "/accept"), null, staff).andExpect(status().isOk());
        assertThat(body(send(post("/api/staff/orders/" + id + "/ready"), null, staff)).get("status").asText())
                .isEqualTo("READY");

        assertThat(body(send(get("/api/driver/jobs"), null, driver)).findValuesAsText("id")).contains(id);
        send(post("/api/driver/jobs/" + id + "/accept"), null, driver).andExpect(status().isOk());
        send(post("/api/driver/jobs/" + id + "/accept"), null, other).andExpect(status().isBadRequest());

        JsonNode tracking = body(send(get("/api/orders/" + id + "/delivery"), null, customer));
        assertThat(tracking.at("/driver/nameEn").asText()).isEqualTo("Omar");
        assertThat(tracking.get("status").asText()).isEqualTo("OUT_FOR_DELIVERY");

        send(post("/api/driver/jobs/" + id + "/location"), Map.of("lat", 31.7125, "lng", 35.1910), driver)
                .andExpect(status().isNoContent());
        send(post("/api/driver/jobs/" + id + "/location"), Map.of("lat", 31.7125, "lng", 35.1910), other)
                .andExpect(status().isBadRequest());
        tracking = body(send(get("/api/orders/" + id + "/delivery"), null, customer));
        assertThat(tracking.at("/position/lat").asDouble()).isEqualTo(31.7125);
        assertThat(tracking.get("progress").asDouble()).isBetween(0.0, 1.0);

        send(post("/api/driver/jobs/" + id + "/delivered"), null, driver).andExpect(status().isOk());
        assertThat(body(send(get("/api/loyalty"), null, customer)).get("points").asInt()).isEqualTo(before + 220);

        send(get("/api/staff/orders"), null, customer).andExpect(status().isForbidden());
        send(get("/api/driver/jobs"), null, staff).andExpect(status().isForbidden());
    }

    @Test
    void soldOutItemsCantBeOrdered() throws Exception {
        String customer = demo("CUSTOMER");
        String staff = demo("STAFF");
        send(put("/api/staff/menu/tb-maqluba/availability"), Map.of("soldOut", true), customer)
                .andExpect(status().isForbidden());
        JsonNode item = body(send(put("/api/staff/menu/tb-maqluba/availability"), Map.of("soldOut", true), staff)
                .andExpect(status().isOk()));
        assertThat(item.get("soldOut").asBoolean()).isTrue();
        assertThat(body(send(get("/api/menu/tb-maqluba"), null, null)).get("soldOut").asBoolean()).isTrue();
        order(customer, "tb-maqluba").andExpect(status().isBadRequest());

        send(put("/api/staff/menu/tb-maqluba/availability"), Map.of("soldOut", false), staff).andExpect(status().isOk());
        order(customer, "tb-maqluba").andExpect(status().isCreated());
    }

    @Test
    void staffCanRejectANewOrderAndPointsComeBack() throws Exception {
        String customer = demo("CUSTOMER");
        String staff = demo("STAFF");
        int before = body(send(get("/api/loyalty"), null, customer)).get("points").asInt();
        String id = body(send(post("/api/orders"), Map.of("branchId", "bjl-old", "fulfillment", "PICKUP",
                "items", new Object[] {Map.of("menuItemId", "zt-qahwa", "quantity", 1)}, "redeemPoints", 500), customer))
                .get("id").asText();
        assertThat(body(send(get("/api/loyalty"), null, customer)).get("points").asInt()).isEqualTo(before - 500);
        assertThat(body(send(post("/api/staff/orders/" + id + "/reject"), null, staff)).get("status").asText())
                .isEqualTo("CANCELLED");
        assertThat(body(send(get("/api/loyalty"), null, customer)).get("points").asInt()).isEqualTo(before);
    }
}
