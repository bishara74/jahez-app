package com.jahez.api.ai;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.node.ArrayNode;
import com.fasterxml.jackson.databind.node.ObjectNode;
import com.jahez.api.model.*;
import com.jahez.api.service.CatalogService;
import com.jahez.api.service.OrderService;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.util.*;
import java.util.concurrent.ConcurrentHashMap;
import java.util.stream.Collectors;

/**
 * The three AI features: chat ordering (tool calling), smart picks (structured JSON) and, in
 * DriverUpdates, live delivery messages. Every feature has a rule-based answer for when the AI is off
 * or fails, and every item the AI names is checked against the real menu before the app sees it.
 */
@Service
public class AiService {

    public record ChatMessage(String role, String text) {}

    public record BagLine(String menuItemId, int quantity) {}

    /** source is "ai" or "rules", so the app (and a reviewer) can tell which answered. */
    public record ChatReply(String text, List<BagLine> items, String source) {}

    public record Pick(String menuItemId, String reasonEn, String reasonAr) {}

    public record Picks(String titleEn, String titleAr, List<Pick> items, String source) {}

    public record Status(boolean enabled, String model) {}

    private final AiClient ai;
    private final CatalogService catalog;
    private final OrderService orders;
    private final Map<String, Picks> picksCache = new ConcurrentHashMap<>();

    public AiService(AiClient ai, CatalogService catalog, OrderService orders) {
        this.ai = ai;
        this.catalog = catalog;
        this.orders = orders;
    }

    public Status status() {
        return new Status(ai.enabled(), ai.enabled() ? ai.model() : null);
    }

    // ---------------------------------------------------------------- chat ordering

    private static final String CHAT_SYSTEM = """
            You are the ordering assistant inside Jahez, a food app for three Palestinian brands:
            Taboon House (brand id "taboon": home-style mains, bakery, soups), Thalj Creamery ("thalj": ice cream,
            sweets, milkshakes) and Zaytoun Café ("zaytoun": coffee, tea, cold drinks, light bites).
            Delivery is in Beit Jala. Prices are in shekels (₪).

            How to work:
            - Always call search_menu before suggesting food. Never invent dishes, prices or ids.
            - When you have a suggestion, call add_to_bag once with menu item ids and quantities.
              Respect any budget: the sum of price x quantity must not go over it. Respect diet and people count.
            - Then answer in the customer's language (Arabic or English, match them), in one to three short,
              warm sentences, naming the items and the total. Light Palestinian Arabic is welcome in Arabic.
            - If nothing fits, say so kindly and offer the closest option.
            - Only talk about this menu and ordering. Politely decline anything else.
            """;

    public ChatReply chat(List<ChatMessage> history, String locale) {
        List<ChatMessage> recent = history == null ? List.of() : history.stream()
                .filter(m -> m.text() != null && !m.text().isBlank())
                .map(m -> new ChatMessage("assistant".equals(m.role()) ? "assistant" : "user",
                        m.text().length() > 500 ? m.text().substring(0, 500) : m.text()))
                .toList();
        if (recent.size() > 8) recent = recent.subList(recent.size() - 8, recent.size());
        if (recent.isEmpty()) return new ChatReply(greeting(locale), List.of(), "rules");
        if (ai.enabled()) {
            try {
                return chatWithAi(recent);
            } catch (AiClient.Unavailable ignored) {
                // fall through to the rules
            }
        }
        return chatWithRules(recent.get(recent.size() - 1).text(), locale);
    }

    private static String greeting(String locale) {
        return "ar".equals(locale) ? "أهلين! شو نفسك تاكل اليوم؟" : "Ahlan! What are you in the mood for?";
    }

    private ChatReply chatWithAi(List<ChatMessage> recent) {
        ArrayNode messages = ai.array();
        messages.add(ai.message("system", CHAT_SYSTEM));
        for (ChatMessage m : recent) messages.add(ai.message(m.role(), m.text()));
        ArrayNode tools = chatTools();
        List<BagLine> bag = List.of();
        for (int round = 0; round < 5; round++) {
            JsonNode msg = ai.complete(messages, tools, 600);
            JsonNode calls = msg.path("tool_calls");
            if (!calls.isArray() || calls.isEmpty()) {
                String text = msg.path("content").asText("").trim();
                if (text.isEmpty()) throw new AiClient.Unavailable("Empty answer", null);
                return new ChatReply(text, bag, "ai");
            }
            messages.add(msg);
            for (JsonNode call : calls) {
                String name = call.path("function").path("name").asText();
                JsonNode args = parseArgs(call.path("function").path("arguments").asText("{}"));
                String result;
                if ("search_menu".equals(name)) {
                    result = searchTool(args);
                } else if ("add_to_bag".equals(name)) {
                    bag = validBag(args.path("items"));
                    result = bagSummary(bag);
                } else {
                    result = "{\"error\":\"unknown tool\"}";
                }
                messages.add(ai.object().put("role", "tool").put("tool_call_id", call.path("id").asText())
                        .put("content", result));
            }
        }
        throw new AiClient.Unavailable("Too many tool rounds", null);
    }

    private JsonNode parseArgs(String raw) {
        try {
            return ai.mapper().readTree(raw.isBlank() ? "{}" : raw);
        } catch (Exception e) {
            return ai.object();
        }
    }

    private ArrayNode chatTools() {
        ArrayNode tools = ai.array();
        ObjectNode search = ai.object();
        search.put("type", "object");
        ObjectNode sp = search.putObject("properties");
        sp.putObject("query").put("type", "string")
                .put("description", "Words to look for in English or Arabic, e.g. 'sweet', 'coffee', 'chicken'. Optional.");
        sp.putObject("brand").put("type", "string").put("description", "taboon, thalj or zaytoun. Optional.");
        sp.putObject("max_price").put("type", "number").put("description", "Highest unit price in shekels. Optional.");
        tools.add(tool("search_menu", "Search the Jahez menu. Returns matching items with id, names, price, "
                + "category, tags, calories and whether it is popular.", search));

        ObjectNode add = ai.object();
        add.put("type", "object");
        ObjectNode items = add.putObject("properties").putObject("items");
        items.put("type", "array");
        ObjectNode item = items.putObject("items");
        item.put("type", "object");
        ObjectNode ip = item.putObject("properties");
        ip.putObject("menu_item_id").put("type", "string");
        ip.putObject("quantity").put("type", "integer").put("minimum", 1).put("maximum", 10);
        item.putArray("required").add("menu_item_id").add("quantity");
        add.putArray("required").add("items");
        tools.add(tool("add_to_bag", "Propose these items for the customer's bag. The app shows them with an "
                + "'Add to bag' button; the customer confirms.", add));
        return tools;
    }

    private ObjectNode tool(String name, String description, ObjectNode parameters) {
        ObjectNode t = ai.object().put("type", "function");
        t.putObject("function").put("name", name).put("description", description).set("parameters", parameters);
        return t;
    }

    private String searchTool(JsonNode args) {
        BigDecimal max = args.hasNonNull("max_price") ? args.get("max_price").decimalValue() : null;
        List<MenuItem> found = MenuRules.search(available(), args.path("query").asText(null),
                args.path("brand").asText(null), max);
        ArrayNode out = ai.array();
        for (MenuItem m : found) {
            ObjectNode o = out.addObject();
            o.put("id", m.id()).put("brand", m.brandId()).put("name_en", m.nameEn()).put("name_ar", m.nameAr())
                    .put("price", m.price()).put("category", m.category()).put("calories", m.calories())
                    .put("popular", m.popular());
            ArrayNode tags = o.putArray("tags");
            m.tags().forEach(tags::add);
        }
        return out.toString();
    }

    private List<BagLine> validBag(JsonNode items) {
        Map<String, Integer> lines = new LinkedHashMap<>();
        if (items.isArray()) {
            for (JsonNode i : items) {
                String id = i.path("menu_item_id").asText();
                int q = Math.max(1, Math.min(10, i.path("quantity").asInt(1)));
                if (catalog.item(id).filter(m -> !m.soldOut()).isPresent()) lines.merge(id, q, Integer::sum);
            }
        }
        return lines.entrySet().stream().map(e -> new BagLine(e.getKey(), e.getValue())).toList();
    }

    private String bagSummary(List<BagLine> bag) {
        if (bag.isEmpty()) return "{\"ok\":false,\"error\":\"none of those ids are on the menu\"}";
        BigDecimal total = bag.stream()
                .map(l -> catalog.item(l.menuItemId()).orElseThrow().price().multiply(BigDecimal.valueOf(l.quantity())))
                .reduce(BigDecimal.ZERO, BigDecimal::add);
        return "{\"ok\":true,\"total\":" + total + "}";
    }

    private ChatReply chatWithRules(String text, String locale) {
        MenuRules.Wish wish = MenuRules.read(text);
        var bag = MenuRules.bag(available(), wish);
        boolean ar = "ar".equals(locale) || text.chars().anyMatch(c -> c >= 0x0600 && c <= 0x06FF);
        if (bag.isEmpty()) {
            return new ChatReply(ar ? "ما لقيت إشي بهالميزانية. جرّب ميزانية أعلى شوي؟"
                    : "I couldn't find anything in that budget. Want to try a little higher?", List.of(), "rules");
        }
        BigDecimal total = bag.entrySet().stream()
                .map(e -> e.getKey().price().multiply(BigDecimal.valueOf(e.getValue())))
                .reduce(BigDecimal.ZERO, BigDecimal::add);
        String names = bag.keySet().stream().map(m -> ar ? m.nameAr() : m.nameEn())
                .collect(Collectors.joining(ar ? " و" : " and "));
        String people = wish.people() > 1 ? (ar ? " لـ" + wish.people() + " أشخاص" : " for " + wish.people()) : "";
        String reply = ar ? "شو رأيك بـ" + names + people + "؟ المجموع ₪" + total.stripTrailingZeros().toPlainString() + "."
                : "How about " + names + people + "? That's ₪" + total.stripTrailingZeros().toPlainString() + " together.";
        List<BagLine> lines = bag.entrySet().stream().map(e -> new BagLine(e.getKey().id(), e.getValue())).toList();
        return new ChatReply(reply, lines, "rules");
    }

    // ---------------------------------------------------------------- smart picks

    private static final String PICKS_SYSTEM = """
            You pick three menu items for a customer of Jahez, a Palestinian food app. Use the time of day and
            what they ordered before; mix familiar and new; vary brands when it makes sense.
            Answer with JSON only, no prose:
            {"title_en": "...", "title_ar": "...", "picks": [{"id": "...", "reason_en": "...", "reason_ar": "..."}]}
            title: at most 5 words, about the moment (e.g. "For a slow Friday morning"). reasons: at most 9 words
            each, specific and friendly, never generic. Only use ids from the menu given.
            """;

    public Picks picks(String customerId, int hour) {
        int h = Math.floorMod(hour, 24);
        List<Order> past = orders.forCustomer(customerId);
        String key = customerId + "|" + daypart(h) + "|" + past.size();
        Picks cached = picksCache.get(key);
        // Staff may have switched a dish off since these were picked.
        if (cached != null && cached.items().stream().allMatch(p -> onSale(p.menuItemId()))) return cached;
        Picks result = null;
        if (ai.enabled()) {
            try {
                result = picksWithAi(h, past);
            } catch (AiClient.Unavailable ignored) {
                // use rules
            }
        }
        if (result == null) result = picksWithRules(h, past);
        if (picksCache.size() > 500) picksCache.clear();
        picksCache.put(key, result);
        return result;
    }

    private Picks picksWithAi(int hour, List<Order> past) {
        StringBuilder menu = new StringBuilder();
        for (MenuItem m : available()) {
            menu.append(m.id()).append(" | ").append(m.brandId()).append(" | ").append(m.nameEn()).append(" | ")
                    .append(m.category()).append(" | ₪").append(m.price()).append(" | ").append(String.join(",", m.tags()))
                    .append(m.popular() ? " | popular" : "").append('\n');
        }
        String history = past.isEmpty() ? "No orders yet." : past.stream().limit(10)
                .flatMap(o -> o.getLines().stream()).collect(Collectors.groupingBy(OrderLine::nameEn,
                        Collectors.summingInt(OrderLine::quantity)))
                .entrySet().stream().map(e -> e.getValue() + " x " + e.getKey()).collect(Collectors.joining(", "));
        ArrayNode messages = ai.array();
        messages.add(ai.message("system", PICKS_SYSTEM));
        messages.add(ai.message("user", "Local time: " + hour + ":00 (" + daypart(hour) + ").\nPast orders: " + history
                + "\nMenu (id | brand | name | category | price | tags):\n" + menu));
        JsonNode answer = ai.parseObject(ai.complete(messages, null, 500).path("content").asText());
        List<Pick> picks = new ArrayList<>();
        Set<String> seen = new HashSet<>();
        for (JsonNode p : answer.path("picks")) {
            String id = p.path("id").asText();
            if (catalog.item(id).filter(m -> !m.soldOut()).isPresent() && seen.add(id) && picks.size() < 3) {
                picks.add(new Pick(id, p.path("reason_en").asText(""), p.path("reason_ar").asText("")));
            }
        }
        String titleEn = answer.path("title_en").asText(""), titleAr = answer.path("title_ar").asText("");
        if (picks.size() < 2 || titleEn.isBlank() || titleAr.isBlank()) throw new AiClient.Unavailable("Weak answer", null);
        return new Picks(titleEn, titleAr, picks, "ai");
    }

    static String daypart(int hour) {
        if (hour >= 5 && hour < 11) return "morning";
        if (hour >= 11 && hour < 16) return "midday";
        if (hour >= 16 && hour < 19) return "afternoon";
        return "evening";
    }

    private Picks picksWithRules(int hour, List<Order> past) {
        String part = daypart(hour);
        List<Pick> picks = new ArrayList<>(switch (part) {
            case "morning" -> List.of(
                    new Pick("zt-qahwa", "Cardamom coffee to start the day", "قهوة بالهيل لبداية اليوم"),
                    new Pick("tb-manakish", "Warm za'atar, straight from the taboon", "زعتر سخن من الطابون"),
                    new Pick("zt-croissant", "A flaky bite on the way out", "لقمة طرية وانت طالع"));
            case "midday" -> List.of(
                    new Pick("tb-musakhan", "Our most loved lunch", "أكثر غدا بنحبوه الناس"),
                    new Pick("tb-maqluba", "Flipped fresh at the table", "مقلوبة مقلوبة عالطاولة"),
                    new Pick("zt-lemonade", "Lemon and mint for the heat", "ليمون ونعنع لحر الظهر"));
            case "afternoon" -> List.of(
                    new Pick("th-knafeh", "The 4 o'clock sweet craving", "لزوم حلو العصر"),
                    new Pick("th-pistachio", "Stretchy booza with real pistachio", "بوظة بالفستق الحلبي"),
                    new Pick("zt-latte", "Rose latte with your sweets", "لاتيه بالورد مع الحلو"));
            default -> List.of(
                    new Pick("tb-falafel", "A light dinner that still fills you", "عشا خفيف وبشبّع"),
                    new Pick("th-pistachio", "A scoop before bed", "كرة بوظة قبل النوم"),
                    new Pick("zt-mint", "Mint tea to end the day", "شاي بالنعنع لآخر اليوم"));
        });
        past.stream().flatMap(o -> o.getLines().stream())
                .collect(Collectors.groupingBy(OrderLine::menuItemId, Collectors.summingInt(OrderLine::quantity)))
                .entrySet().stream().max(Map.Entry.comparingByValue())
                .ifPresent(fav -> {
                    picks.removeIf(p -> p.menuItemId().equals(fav.getKey()));
                    picks.add(0, new Pick(fav.getKey(), "Your usual, one tap away", "طلبك المعتاد بكبسة"));
                });
        picks.removeIf(p -> !onSale(p.menuItemId()));
        // Sold-out picks make room for the most loved dishes that are still on.
        available().stream().sorted(Comparator.comparing((MenuItem m) -> !m.popular()))
                .filter(m -> picks.stream().noneMatch(p -> p.menuItemId().equals(m.id())))
                .limit(Math.max(0, 3 - picks.size())).toList()
                .forEach(m -> picks.add(new Pick(m.id(), "Always a good idea", "دايمًا اختيار موفق")));
        while (picks.size() > 3) picks.remove(picks.size() - 1);
        Bilingual title = switch (part) {
            case "morning" -> new Bilingual("Good morning picks", "صباحك سكر");
            case "midday" -> new Bilingual("Lunch, sorted", "الغدا جاهز");
            case "afternoon" -> new Bilingual("Something for the afternoon", "لزوم العصرية");
            default -> new Bilingual("Tonight's picks", "اختيارات الليلة");
        };
        return new Picks(title.en(), title.ar(), picks, "rules");
    }

    private boolean onSale(String itemId) {
        return catalog.item(itemId).filter(m -> !m.soldOut()).isPresent();
    }

    /** The assistant never suggests items staff marked as sold out. */
    private List<MenuItem> available() {
        return catalog.menu(null).stream().filter(m -> !m.soldOut()).toList();
    }
}
