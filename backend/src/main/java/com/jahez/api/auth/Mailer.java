package com.jahez.api.auth;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;

import java.util.List;
import java.util.Map;

/**
 * Sends account emails through Resend (RESEND_API_KEY, MAIL_FROM). Without a key the link is only logged,
 * which is enough for local development.
 */
@Component
public class Mailer {

    private static final Logger log = LoggerFactory.getLogger(Mailer.class);

    private final String apiKey;
    private final String from;
    private final RestClient http;

    public Mailer(@Value("${jahez.mail.resend-api-key:}") String apiKey,
                  @Value("${jahez.mail.from:Jahez <onboarding@resend.dev>}") String from) {
        this.apiKey = apiKey == null ? "" : apiKey.trim();
        this.from = from;
        this.http = RestClient.builder().baseUrl("https://api.resend.com").build();
    }

    public boolean enabled() { return !apiKey.isEmpty(); }

    public void passwordReset(String to, String name, String link) {
        String text = "Ahlan " + name + ",\n\nSomeone asked to reset the password for your Jahez account. "
                + "Open this link within 30 minutes to choose a new one:\n\n" + link
                + "\n\nIf it wasn't you, ignore this email and your password stays the same.\n\nJahez";
        String html = "<p>Ahlan " + escape(name) + ",</p><p>Someone asked to reset the password for your Jahez "
                + "account. Open this link within 30 minutes to choose a new one:</p><p><a href=\"" + escape(link)
                + "\">Choose a new password</a></p><p>If it wasn't you, ignore this email and your password stays "
                + "the same.</p><p>Jahez</p>";
        send(to, "Reset your Jahez password", text, html);
    }

    private void send(String to, String subject, String text, String html) {
        if (!enabled()) {
            log.info("Email not sent (no RESEND_API_KEY). To {}: {}\n{}", to, subject, text);
            return;
        }
        try {
            http.post().uri("/emails")
                    .header("Authorization", "Bearer " + apiKey)
                    .header("User-Agent", "jahez-api/1.0")
                    .contentType(MediaType.APPLICATION_JSON)
                    .body(Map.of("from", from, "to", List.of(to), "subject", subject, "text", text, "html", html))
                    .retrieve().toBodilessEntity();
        } catch (RuntimeException e) {
            // Never tell the caller: the forgot-password answer must look the same either way.
            log.warn("Resend failed for {}: {}", subject, e.getMessage());
        }
    }

    private static String escape(String s) {
        return s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;");
    }
}
