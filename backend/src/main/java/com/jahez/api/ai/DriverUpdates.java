package com.jahez.api.ai;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.node.ArrayNode;
import com.jahez.api.model.*;
import org.springframework.stereotype.Service;

import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

/**
 * One-line delivery updates ("Rami is on Virgin Mary Street, almost at your door").
 * A written template answers straight away; when the AI is on, a fresh line is generated in the
 * background once per stage of the trip and used from the next poll. Polls never wait for the AI.
 */
@Service
public class DriverUpdates {

    private final AiClient ai;
    private final Map<String, Bilingual> written = new ConcurrentHashMap<>();
    private final Map<String, Boolean> pending = new ConcurrentHashMap<>();
    private final ExecutorService worker = Executors.newSingleThreadExecutor(r -> {
        Thread t = new Thread(r, "driver-updates");
        t.setDaemon(true);
        return t;
    });

    public DriverUpdates(AiClient ai) {
        this.ai = ai;
    }

    private enum Stage { LEFT, ON_STREET, NEAR, DELIVERED }

    public Bilingual update(Order order, Driver driver, Branch branch, Address address, StreetName street,
                            double progress) {
        Stage stage = switch (order.getStatus()) {
            case DELIVERED -> Stage.DELIVERED;
            case OUT_FOR_DELIVERY -> progress < 0.08 ? Stage.LEFT : progress > 0.85 ? Stage.NEAR : Stage.ON_STREET;
            default -> null;
        };
        if (stage == null) return null;
        Bilingual template = template(stage, driver, branch, address, street);
        if (!ai.enabled() || stage == Stage.DELIVERED) return template;

        String key = order.getId() + "|" + stage + "|" + (street == null ? "" : street.en());
        Bilingual done = written.get(key);
        if (done != null) return done;
        if (pending.putIfAbsent(key, true) == null) {
            worker.submit(() -> {
                try {
                    written.put(key, generate(stage, driver, branch, address, street));
                } catch (RuntimeException ignored) {
                    written.put(key, template);
                } finally {
                    pending.remove(key);
                    if (written.size() > 2000) written.clear();
                }
            });
        }
        return template;
    }

    static Bilingual template(Stage stage, Driver d, Branch branch, Address address, StreetName street) {
        String en = d.nameEn(), ar = d.nameAr();
        String streetEn = street == null ? null : street.en(), streetAr = street == null ? null : street.ar();
        return switch (stage) {
            case LEFT -> new Bilingual(en + " just left " + branch.nameEn() + " with your order.",
                    ar + " طلع من " + branch.nameAr() + " ومعه طلبك.");
            case ON_STREET -> streetEn == null
                    ? new Bilingual(en + " is on the way to " + address.labelEn().toLowerCase() + ".",
                    ar + " بالطريق لـ" + address.labelAr() + ".")
                    : new Bilingual(en + " is on " + streetEn + ", heading your way.",
                    ar + " في " + streetAr + " وجاي عليك.");
            case NEAR -> streetEn == null
                    ? new Bilingual(en + " is almost at your door.", ar + " قرّب يوصل لبابك.")
                    : new Bilingual(en + " is on " + streetEn + ", almost at your door.",
                    ar + " في " + streetAr + "، قرّب يوصل لبابك.");
            case DELIVERED -> new Bilingual("Delivered. Enjoy your meal!", "وصل الطلب. صحتين وعافية!");
        };
    }

    private Bilingual generate(Stage stage, Driver d, Branch branch, Address address, StreetName street) {
        String facts = "Driver: " + d.nameEn() + " (" + d.nameAr() + ") on a " + d.vehicleEn().toLowerCase()
                + ". From: " + branch.nameEn() + ". To: the customer's " + address.labelEn().toLowerCase() + ", "
                + address.detailEn() + ". Stage: " + switch (stage) {
                    case LEFT -> "just left the branch";
                    case ON_STREET -> "driving on " + (street == null ? "the way" : street.en() + " (" + street.ar() + ")");
                    case NEAR -> "less than a minute away" + (street == null ? "" : ", on " + street.en());
                    case DELIVERED -> "delivered";
                } + ".";
        ArrayNode messages = ai.array();
        messages.add(ai.message("system", """
                You write the one-line live update a food delivery app shows while the driver is on the way,
                in Beit Jala, Palestine. Warm, specific, at most 14 words, no emoji, no times or minutes.
                Use only the facts given. Answer with JSON only: {"en": "...", "ar": "..."}.
                The Arabic should sound natural (light Palestinian dialect is good)."""));
        messages.add(ai.message("user", facts));
        JsonNode j = ai.parseObject(ai.complete(messages, null, 200).path("content").asText());
        String en = j.path("en").asText(""), ar = j.path("ar").asText("");
        if (en.isBlank() || ar.isBlank() || en.length() > 160 || ar.length() > 160) {
            throw new AiClient.Unavailable("Weak update", null);
        }
        return new Bilingual(en, ar);
    }
}
