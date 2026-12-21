package com.jahez.api.web;

import com.jahez.api.ai.AiService;
import com.jahez.api.auth.CurrentUser;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/** AI features. Each answer says whether the AI or the built-in rules produced it. */
@RestController
@RequestMapping("/api/ai")
public class AiController {

    public record ChatRequest(String locale, List<AiService.ChatMessage> messages) {}

    private final AiService ai;

    public AiController(AiService ai) {
        this.ai = ai;
    }

    @GetMapping
    public AiService.Status status() { return ai.status(); }

    @PostMapping("/chat")
    public AiService.ChatReply chat(@RequestBody ChatRequest req) {
        return ai.chat(req.messages(), req.locale());
    }

    /** hour is the customer's local hour (0-23), since the server runs in UTC. */
    @GetMapping("/picks")
    public AiService.Picks picks(@AuthenticationPrincipal Jwt jwt, @RequestParam(defaultValue = "12") int hour) {
        return ai.picks(CurrentUser.of(jwt).id(), hour);
    }
}
