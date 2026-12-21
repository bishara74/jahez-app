package com.jahez.api.ai;

import com.jahez.api.service.CatalogService;
import com.jahez.api.service.OrderService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.test.web.client.MockRestServiceServer;
import org.springframework.web.client.RestClient;

import java.math.BigDecimal;
import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.*;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withSuccess;

@SpringBootTest
class AiServiceTest {

    @Autowired AiService ai;          // no OPENROUTER_API_KEY in tests: rules answer
    @Autowired CatalogService catalog;
    @Autowired OrderService orders;

    private BigDecimal total(List<AiService.BagLine> bag) {
        return bag.stream().map(l -> catalog.item(l.menuItemId()).orElseThrow().price()
                .multiply(BigDecimal.valueOf(l.quantity()))).reduce(BigDecimal.ZERO, BigDecimal::add);
    }

    @Test
    void rulesFindSomethingSweetInBudget() {
        var reply = ai.chat(List.of(new AiService.ChatMessage("user", "something sweet under ₪20")), "en");
        assertThat(reply.source()).isEqualTo("rules");
        assertThat(reply.items()).isNotEmpty();
        assertThat(total(reply.items())).isLessThanOrEqualTo(new BigDecimal("20"));
        assertThat(reply.items()).allMatch(l -> {
            var m = catalog.item(l.menuItemId()).orElseThrow();
            return m.brandId().equals("thalj") || m.tags().contains("sweet");
        });
    }

    @Test
    void rulesUnderstandArabicAndPeople() {
        var reply = ai.chat(List.of(new AiService.ChatMessage("user", "بدي غدا لـ2 أشخاص بحدود 70 شيكل")), "ar");
        assertThat(reply.text()).contains("₪");
        assertThat(reply.items()).isNotEmpty().allMatch(l -> l.quantity() == 2);
        assertThat(total(reply.items())).isLessThanOrEqualTo(new BigDecimal("70"));
        assertThat(catalog.item(reply.items().get(0).menuItemId()).orElseThrow().category()).isEqualTo("Mains");
    }

    @Test
    void picksFollowTheClock() {
        var morning = ai.picks("picks-test", 8);
        assertThat(morning.items()).hasSize(3);
        assertThat(morning.items()).extracting(AiService.Pick::menuItemId).contains("zt-qahwa");
        assertThat(ai.picks("picks-test", 21).titleEn()).isEqualTo("Tonight's picks");
    }

    @Test
    void chatRunsTheToolLoopAndDropsMadeUpItems() {
        RestClient.Builder builder = RestClient.builder();
        MockRestServiceServer server = MockRestServiceServer.bindTo(builder).build();
        AiClient client = new AiClient(builder, "test-key", "anthropic/claude-haiku-5.5", "https://openrouter.test/api/v1", 40);

        server.expect(requestTo("https://openrouter.test/api/v1/chat/completions"))
                .andExpect(header("Authorization", "Bearer test-key"))
                .andExpect(jsonPath("$.model").value("anthropic/claude-haiku-5.5"))
                .andExpect(jsonPath("$.tools[0].function.name").value("search_menu"))
                .andRespond(withSuccess("""
                        {"choices":[{"message":{"role":"assistant","content":null,"tool_calls":[
                          {"id":"c1","type":"function","function":{"name":"search_menu","arguments":"{\\"query\\":\\"pistachio\\"}"}}]}}]}
                        """, MediaType.APPLICATION_JSON));
        server.expect(requestTo("https://openrouter.test/api/v1/chat/completions"))
                .andExpect(jsonPath("$.messages[3].role").value("tool"))
                .andExpect(jsonPath("$.messages[3].content").value(org.hamcrest.Matchers.containsString("th-pistachio")))
                .andRespond(withSuccess("""
                        {"choices":[{"message":{"role":"assistant","content":null,"tool_calls":[
                          {"id":"c2","type":"function","function":{"name":"add_to_bag","arguments":"{\\"items\\":[{\\"menu_item_id\\":\\"th-pistachio\\",\\"quantity\\":2},{\\"menu_item_id\\":\\"made-up\\",\\"quantity\\":1}]}"}}]}}]}
                        """, MediaType.APPLICATION_JSON));
        server.expect(requestTo("https://openrouter.test/api/v1/chat/completions"))
                .andExpect(jsonPath("$.messages[5].content").value("{\"ok\":true,\"total\":32}"))
                .andRespond(withSuccess("""
                        {"choices":[{"message":{"role":"assistant","content":"Two Pistachio Booza, ₪32. Sahtein!"}}]}
                        """, MediaType.APPLICATION_JSON));

        var service = new AiService(client, catalog, orders);
        var reply = service.chat(List.of(new AiService.ChatMessage("user", "pistachio ice cream for two")), "en");

        server.verify();
        assertThat(reply.source()).isEqualTo("ai");
        assertThat(reply.text()).contains("Pistachio");
        assertThat(reply.items()).containsExactly(new AiService.BagLine("th-pistachio", 2));
    }

    @Test
    void menuRulesReadBudgetAndPeople() {
        var w = MenuRules.read("lunch for 3 under 90");
        assertThat(w.budget()).isEqualByComparingTo("90");
        assertThat(w.people()).isEqualTo(3);
        assertThat(w.intents()).contains("meal");
        assertThat(MenuRules.read("حلو بأقل من ٢٠").budget()).isEqualByComparingTo("20");
    }

    @Test
    void aVeganRequestNeverGetsDairyWhenNoMainFits() {
        // One of the app's own example prompts. No vegan main is light, so it widens the kind of dish, not the diet.
        var reply = ai.chat(List.of(new AiService.ChatMessage("user", "a light vegan dinner")), "en");
        assertThat(reply.items()).isNotEmpty().allMatch(l ->
                catalog.item(l.menuItemId()).orElseThrow().tags().contains("vegan"));
    }
}
