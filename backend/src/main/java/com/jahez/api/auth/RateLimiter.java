package com.jahez.api.auth;

import org.springframework.stereotype.Component;

import java.time.Clock;
import java.time.Duration;
import java.util.ArrayDeque;
import java.util.Deque;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;

/**
 * Sliding-window limits for sign-in, sign-up and password reset, kept in memory. One Render instance runs the
 * API, so this is enough; several instances would need a shared store such as Redis.
 */
@Component
public class RateLimiter {

    private final Map<String, Deque<Long>> hits = new ConcurrentHashMap<>();
    private final Clock clock;

    public RateLimiter() {
        this(Clock.systemUTC());
    }

    RateLimiter(Clock clock) {
        this.clock = clock;
    }

    /** Records a hit for key and throws 429 once more than max hits fall inside window. */
    public void hit(String key, int max, Duration window) {
        long now = clock.millis();
        Deque<Long> q = hits.computeIfAbsent(key, k -> new ArrayDeque<>());
        synchronized (q) {
            while (!q.isEmpty() && q.peekFirst() <= now - window.toMillis()) q.pollFirst();
            if (q.size() >= max) throw AuthException.tooMany();
            q.addLast(now);
        }
        if (hits.size() > 50_000) hits.entrySet().removeIf(e -> e.getValue().isEmpty());
    }

    public void clear(String key) {
        hits.remove(key);
    }
}
