package com.jahez.api.ai;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.databind.node.ArrayNode;
import com.fasterxml.jackson.databind.node.ObjectNode;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.MediaType;
import org.springframework.http.client.SimpleClientHttpRequestFactory;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;

import java.time.Duration;
import java.time.Instant;
import java.util.ArrayDeque;
import java.util.Deque;

/**
 * Minimal client for OpenRouter's OpenAI-compatible Chat Completions API
 * (POST {base}/chat/completions with a Bearer key). Any OpenRouter model works; set AI_MODEL.
 * With no OPENROUTER_API_KEY the client reports itself disabled and callers use their rule-based fallback.
 */
@Component
public class AiClient {

    private static final Logger log = LoggerFactory.getLogger(AiClient.class);

    /** Thrown when the AI can't be used right now (no key, rate limit, network or API error). */
    public static class Unavailable extends RuntimeException {
        Unavailable(String message, Throwable cause) { super(message, cause); }
    }

    private final ObjectMapper json = new ObjectMapper();
    private final RestClient http;
    private final String apiKey;
    private final String model;
    private final int maxCallsPerMinute;
    private final Deque<Instant> recentCalls = new ArrayDeque<>();

    @Autowired
    public AiClient(@Value("${OPENROUTER_API_KEY:}") String apiKey,
                    @Value("${AI_MODEL:anthropic/claude-haiku-5.5}") String model,
                    @Value("${AI_BASE_URL:https://openrouter.ai/api/v1}") String baseUrl,
                    @Value("${AI_MAX_CALLS_PER_MINUTE:40}") int maxCallsPerMinute) {
        this(RestClient.builder().requestFactory(timeouts()), apiKey, model, baseUrl, maxCallsPerMinute);
    }

    private static SimpleClientHttpRequestFactory timeouts() {
        var factory = new SimpleClientHttpRequestFactory();
        factory.setConnectTimeout(Duration.ofSeconds(5));
        factory.setReadTimeout(Duration.ofSeconds(25));
        return factory;
    }

    AiClient(RestClient.Builder builder, String apiKey, String model, String baseUrl, int maxCallsPerMinute) {
        this.apiKey = apiKey == null ? "" : apiKey.trim();
        this.model = model;
        this.maxCallsPerMinute = maxCallsPerMinute;
        this.http = builder.baseUrl(baseUrl)
                .defaultHeader("Authorization", "Bearer " + this.apiKey)
                // Optional OpenRouter attribution headers.
                .defaultHeader("X-Title", "Jahez demo")
                .build();
    }

    public boolean enabled() { return !apiKey.isBlank(); }

    public String model() { return model; }

    public ObjectNode object() { return json.createObjectNode(); }

    public ArrayNode array() { return json.createArrayNode(); }

    public ObjectMapper mapper() { return json; }

    /** A chat message object: {"role": role, "content": content}. */
    public ObjectNode message(String role, String content) {
        return object().put("role", role).put("content", content);
    }

    /**
     * Sends one Chat Completions request and returns choices[0].message.
     * tools may be null. Temperature is kept low so answers stay grounded in the menu.
     */
    public JsonNode complete(ArrayNode messages, ArrayNode tools, int maxTokens) {
        if (!enabled()) throw new Unavailable("No OPENROUTER_API_KEY set", null);
        takeRateSlot();
        ObjectNode body = object().put("model", model).put("max_tokens", maxTokens).put("temperature", 0.4);
        body.set("messages", messages);
        if (tools != null && !tools.isEmpty()) body.set("tools", tools);
        try {
            JsonNode res = http.post().uri("/chat/completions").contentType(MediaType.APPLICATION_JSON)
                    .body(body.toString()).retrieve().body(JsonNode.class);
            JsonNode msg = res == null ? null : res.path("choices").path(0).path("message");
            if (msg == null || msg.isMissingNode()) throw new Unavailable("Empty response from " + model, null);
            return msg;
        } catch (Unavailable e) {
            throw e;
        } catch (RuntimeException e) {
            log.warn("AI call failed: {}", e.getMessage());
            throw new Unavailable("AI call failed", e);
        }
    }

    /** Parses the first JSON object found in a model's text answer. */
    public JsonNode parseObject(String text) {
        if (text == null) throw new Unavailable("No content", null);
        int start = text.indexOf('{'), end = text.lastIndexOf('}');
        if (start < 0 || end <= start) throw new Unavailable("No JSON in answer", null);
        try {
            return json.readTree(text.substring(start, end + 1));
        } catch (Exception e) {
            throw new Unavailable("Bad JSON in answer", e);
        }
    }

    /** A small global limit so a public demo can't run up the bill. */
    private synchronized void takeRateSlot() {
        Instant now = Instant.now();
        while (!recentCalls.isEmpty() && recentCalls.peekFirst().isBefore(now.minusSeconds(60))) recentCalls.pollFirst();
        if (recentCalls.size() >= maxCallsPerMinute) throw new Unavailable("Rate limit reached", null);
        recentCalls.addLast(now);
    }
}
