package com.jahez.api.live;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.jahez.api.auth.CurrentUser;
import com.jahez.api.auth.Role;
import com.jahez.api.auth.TokenService;
import com.jahez.api.model.Fulfillment;
import com.jahez.api.model.GeoPoint;
import com.jahez.api.model.Order;
import com.jahez.api.service.OrderEvents;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;
import org.springframework.web.socket.CloseStatus;
import org.springframework.web.socket.TextMessage;
import org.springframework.web.socket.WebSocketSession;
import org.springframework.web.socket.handler.ConcurrentWebSocketSessionDecorator;
import org.springframework.web.socket.handler.TextWebSocketHandler;

import java.io.IOException;
import java.time.Duration;
import java.time.Instant;
import java.util.LinkedHashMap;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import java.util.function.Predicate;

/**
 * One WebSocket per open app at /ws. The app's first message is {"type":"auth","token":"<access token>"}
 * (browsers can't set headers on a socket, and a token in the URL would end up in logs).
 * After that the server only sends small nudges: which order changed, or where its driver is, and the app
 * fetches what it needs through the normal API. Polling stays as a slow fallback in the app.
 */
@Component
public class LiveHub extends TextWebSocketHandler implements OrderEvents {

    private static final Logger log = LoggerFactory.getLogger(LiveHub.class);
    private static final Duration AUTH_WINDOW = Duration.ofSeconds(10);

    private record Peer(WebSocketSession socket, Instant openedAt, CurrentUser user) {
        Peer signedIn(CurrentUser u) { return new Peer(socket, openedAt, u); }
    }

    private final Map<String, Peer> peers = new ConcurrentHashMap<>();
    private final TokenService tokens;
    private final ObjectMapper json;

    public LiveHub(TokenService tokens, ObjectMapper json) {
        this.tokens = tokens;
        this.json = json;
    }

    @Override
    public void afterConnectionEstablished(WebSocketSession session) {
        var safe = new ConcurrentWebSocketSessionDecorator(session, 5_000, 64 * 1024);
        peers.put(session.getId(), new Peer(safe, Instant.now(), null));
    }

    @Override
    protected void handleTextMessage(WebSocketSession session, TextMessage message) throws IOException {
        Peer peer = peers.get(session.getId());
        if (peer == null) return;
        JsonNode msg;
        try {
            msg = json.readTree(message.getPayload());
        } catch (IOException e) {
            session.close(CloseStatus.BAD_DATA);
            return;
        }
        if (!"auth".equals(msg.path("type").asText())) return;
        try {
            CurrentUser user = CurrentUser.of(tokens.decoder().decode(msg.path("token").asText()));
            peers.put(session.getId(), peer.signedIn(user));
            send(peer.socket(), Map.of("type", "ready"));
        } catch (RuntimeException e) {
            // Expired or forged token: the app refreshes and reconnects.
            send(peer.socket(), Map.of("type", "unauthorized"));
            session.close(new CloseStatus(4401, "Sign in again"));
        }
    }

    @Override
    public void afterConnectionClosed(WebSocketSession session, CloseStatus status) {
        peers.remove(session.getId());
    }

    @Override
    public void handleTransportError(WebSocketSession session, Throwable exception) {
        peers.remove(session.getId());
    }

    // ---- OrderEvents -------------------------------------------------------------------------------------

    @Override
    public void changed(Order order) {
        Map<String, Object> nudge = Map.of("type", "order", "id", order.getId(), "status", order.getStatus().name());
        broadcast(u -> u.id().equals(order.getCustomerId()), nudge);
        broadcast(u -> u.role() == Role.STAFF || u.role() == Role.ADMIN, Map.of("type", "board"));
        if (order.getFulfillment() == Fulfillment.DELIVERY) {
            broadcast(u -> u.role() == Role.DRIVER, Map.of("type", "jobs"));
        }
    }

    @Override
    public void driverLocation(Order order, GeoPoint point) {
        Map<String, Object> msg = new LinkedHashMap<>();
        msg.put("type", "location");
        msg.put("id", order.getId());
        msg.put("lat", point.lat());
        msg.put("lng", point.lng());
        broadcast(u -> u.id().equals(order.getCustomerId()), msg);
    }

    // ---- housekeeping ------------------------------------------------------------------------------------

    /** Keeps proxies from closing quiet sockets, and drops sockets that never signed in. */
    @Scheduled(fixedDelay = 25_000)
    public void heartbeat() {
        Instant cutoff = Instant.now().minus(AUTH_WINDOW);
        for (Peer p : peers.values()) {
            if (p.user() == null && p.openedAt().isBefore(cutoff)) {
                close(p);
            } else if (p.user() != null) {
                send(p.socket(), Map.of("type", "ping"));
            }
        }
    }

    public int connected() { return peers.size(); }

    private void broadcast(Predicate<CurrentUser> who, Map<String, Object> msg) {
        for (Peer p : peers.values()) {
            if (p.user() != null && who.test(p.user())) send(p.socket(), msg);
        }
    }

    private void send(WebSocketSession socket, Map<String, Object> msg) {
        if (!socket.isOpen()) return;
        try {
            socket.sendMessage(new TextMessage(json.writeValueAsString(msg)));
        } catch (IOException | IllegalStateException e) {
            log.debug("Dropping socket {}: {}", socket.getId(), e.getMessage());
            peers.remove(socket.getId());
        }
    }

    private void close(Peer p) {
        peers.remove(p.socket().getId());
        try {
            p.socket().close(new CloseStatus(4401, "Sign in first"));
        } catch (IOException ignored) {
            // already gone
        }
    }
}
