package com.jahez.api.live;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.web.client.TestRestTemplate;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.http.HttpEntity;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.test.context.TestPropertySource;
import org.springframework.web.socket.TextMessage;
import org.springframework.web.socket.WebSocketSession;
import org.springframework.web.socket.client.standard.StandardWebSocketClient;
import org.springframework.web.socket.handler.TextWebSocketHandler;

import java.util.Map;
import java.util.concurrent.BlockingQueue;
import java.util.concurrent.LinkedBlockingQueue;
import java.util.concurrent.TimeUnit;

import static org.assertj.core.api.Assertions.assertThat;

/** A real socket against a real server: signing in, then being nudged when an order changes. */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT)
@TestPropertySource(properties = {"jahez.orders.step-seconds=600", "jahez.delivery.drive-seconds=600",
        "jahez.delivery.driver-wait-seconds=600"})
class LiveHubTest {

    @LocalServerPort int port;
    @Autowired TestRestTemplate http;
    @Autowired ObjectMapper json;

    private JsonNode post(String path, Object body, String token) throws Exception {
        HttpHeaders h = new HttpHeaders();
        h.setContentType(MediaType.APPLICATION_JSON);
        if (token != null) h.setBearerAuth(token);
        String res = http.postForObject(path, new HttpEntity<>(json.writeValueAsString(body), h), String.class);
        return json.readTree(res);
    }

    private String demo(String role) throws Exception {
        return post("/api/auth/demo", Map.of("role", role), null).get("accessToken").asText();
    }

    private record Socket(WebSocketSession session, BlockingQueue<JsonNode> inbox) {}

    private Socket open(String token) throws Exception {
        BlockingQueue<JsonNode> inbox = new LinkedBlockingQueue<>();
        WebSocketSession s = new StandardWebSocketClient().execute(new TextWebSocketHandler() {
            @Override
            protected void handleTextMessage(WebSocketSession session, TextMessage message) throws Exception {
                inbox.add(json.readTree(message.getPayload()));
            }
        }, "ws://localhost:" + port + "/ws").get(5, TimeUnit.SECONDS);
        s.sendMessage(new TextMessage(json.writeValueAsString(Map.of("type", "auth", "token", token))));
        return new Socket(s, inbox);
    }

    private JsonNode next(Socket s, String type) throws Exception {
        long end = System.currentTimeMillis() + 5000;
        while (System.currentTimeMillis() < end) {
            JsonNode m = s.inbox().poll(200, TimeUnit.MILLISECONDS);
            if (m != null && type.equals(m.path("type").asText())) return m;
        }
        throw new AssertionError("no " + type + " message");
    }

    @Test
    void customerAndKitchenAreNudgedWhenAnOrderChanges() throws Exception {
        String customer = demo("CUSTOMER");
        String staff = demo("STAFF");
        Socket mine = open(customer);
        Socket kitchen = open(staff);
        Socket stranger = open(demo("CUSTOMER"));
        next(mine, "ready");
        next(kitchen, "ready");
        next(stranger, "ready");

        JsonNode order = post("/api/orders", Map.of("branchId", "bjl-old", "fulfillment", "PICKUP",
                "items", new Object[] {Map.of("menuItemId", "tb-falafel", "quantity", 1)}, "redeemPoints", 0),
                customer);
        String id = order.get("id").asText();

        JsonNode nudge = next(mine, "order");
        assertThat(nudge.get("id").asText()).isEqualTo(id);
        next(kitchen, "board");

        post("/api/staff/orders/" + id + "/accept", Map.of(), staff);
        assertThat(next(mine, "order").get("status").asText()).isEqualTo("PREPARING");

        // Another customer hears nothing about it.
        assertThat(stranger.inbox().stream().noneMatch(m -> "order".equals(m.path("type").asText()))).isTrue();
    }

    @Test
    void aBadTokenIsTurnedAway() throws Exception {
        Socket s = open("not-a-token");
        next(s, "unauthorized");
    }
}
