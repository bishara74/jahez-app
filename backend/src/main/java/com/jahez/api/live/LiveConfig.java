package com.jahez.api.live;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.scheduling.TaskScheduler;
import org.springframework.scheduling.concurrent.ThreadPoolTaskScheduler;
import org.springframework.web.socket.config.annotation.EnableWebSocket;
import org.springframework.web.socket.config.annotation.WebSocketConfigurer;
import org.springframework.web.socket.config.annotation.WebSocketHandlerRegistry;

@Configuration
@EnableWebSocket
public class LiveConfig implements WebSocketConfigurer {

    private final LiveHub hub;

    public LiveConfig(LiveHub hub) {
        this.hub = hub;
    }

    /**
     * @EnableWebSocket adds a do-nothing scheduler for SockJS; without a bean named taskScheduler the
     * @Scheduled order simulator would pick that one up and never run.
     */
    @Bean
    public TaskScheduler taskScheduler() {
        ThreadPoolTaskScheduler s = new ThreadPoolTaskScheduler();
        s.setPoolSize(2);
        s.setThreadNamePrefix("jahez-tick-");
        return s;
    }

    @Override
    public void registerWebSocketHandlers(WebSocketHandlerRegistry registry) {
        // Any origin, like the REST API: the socket carries no cookies and is useless without a token.
        registry.addHandler(hub, "/ws").setAllowedOriginPatterns("*");
    }
}
