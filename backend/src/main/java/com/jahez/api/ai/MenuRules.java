package com.jahez.api.ai;

import com.jahez.api.model.MenuItem;

import java.math.BigDecimal;
import java.util.*;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/**
 * Plain keyword rules over the menu, in English and Arabic. They power the menu search tool the
 * AI calls, and they are the whole answer when no AI key is configured.
 */
public final class MenuRules {

    private MenuRules() {}

    /** What a request asks for: budget, people, and matched item ids per intent. */
    public record Wish(BigDecimal budget, int people, Set<String> intents) {}

    private record Intent(String name, List<String> words) {}

    private static final List<Intent> INTENTS = List.of(
            new Intent("sweet", List.of("sweet", "dessert", "sugar", "treat", "حلو", "حلى", "تحلاية", "تحلية", "سكر")),
            new Intent("icecream", List.of("ice cream", "icecream", "booza", "gelato", "sorbet", "بوظة", "بوظه", "ايس كريم", "آيس كريم")),
            new Intent("cold", List.of("cold", "refresh", "hot day", "chill", "بارد", "منعش", "شوب", "حر")),
            new Intent("coffee", List.of("coffee", "latte", "espresso", "caffeine", "قهوة", "قهوه", "لاتيه")),
            new Intent("tea", List.of("tea", "شاي")),
            new Intent("breakfast", List.of("breakfast", "morning", "فطور", "ترويقة", "صباح")),
            new Intent("meal", List.of("hungry", "meal", "lunch", "dinner", "filling", "جوعان", "جوعانة", "غدا", "عشا", "وجبة", "أكلة", "اكلة")),
            new Intent("vegan", List.of("vegan", "plant", "نباتي")),
            new Intent("vegetarian", List.of("vegetarian", "veggie", "no meat", "بدون لحم", "نباتي")),
            new Intent("light", List.of("light", "healthy", "diet", "low cal", "خفيف", "صحي", "دايت")),
            new Intent("chicken", List.of("chicken", "دجاج", "جاج")),
            new Intent("soup", List.of("soup", "شوربة", "شوربه")),
            new Intent("taboon", List.of("taboon", "طابون")),
            new Intent("thalj", List.of("thalj", "creamery", "ثلج")),
            new Intent("zaytoun", List.of("zaytoun", "café", "cafe", "زيتون", "كافيه")));

    private static final Pattern BUDGET = Pattern.compile(
            "(?:under|below|less than|max|up to|budget|within|أقل من|اقل من|تحت|بحدود|حدود|ب)\\s*₪?\\s*(\\d{1,4})|(\\d{1,4})\\s*(?:₪|nis|ils|shekels?|شيكل|شواكل)",
            Pattern.CASE_INSENSITIVE);
    private static final Pattern PEOPLE = Pattern.compile(
            "(?:for|ل|لـ)\\s*(\\d{1,2})\\s*(?:people|persons|of us|اشخاص|أشخاص|نفر|انفار)?|(\\d{1,2})\\s*(?:people|persons|اشخاص|أشخاص|نفر)",
            Pattern.CASE_INSENSITIVE);

    public static Wish read(String text) {
        StringBuilder sb = new StringBuilder();
        for (char ch : text.toLowerCase(Locale.ROOT).toCharArray()) {
            // Arabic-Indic digits (٠-٩, ۰-۹) count as numbers too.
            if (ch >= '\u0660' && ch <= '\u0669') ch = (char) ('0' + ch - '\u0660');
            else if (ch >= '\u06F0' && ch <= '\u06F9') ch = (char) ('0' + ch - '\u06F0');
            sb.append(ch);
        }
        String t = sb.toString();
        BigDecimal budget = null;
        Matcher b = BUDGET.matcher(t);
        if (b.find()) budget = new BigDecimal(b.group(1) != null ? b.group(1) : b.group(2));
        int people = 1;
        Matcher p = PEOPLE.matcher(t);
        while (p.find()) {
            String n = p.group(1) != null ? p.group(1) : p.group(2);
            int v = Integer.parseInt(n);
            if (budget == null || v != budget.intValue()) people = Math.max(1, Math.min(6, v));
        }
        Set<String> intents = new LinkedHashSet<>();
        for (Intent i : INTENTS) {
            for (String w : i.words()) {
                if (t.contains(w)) { intents.add(i.name()); break; }
            }
        }
        return new Wish(budget, people, intents);
    }

    static boolean matches(MenuItem m, String intent) {
        String c = m.category();
        return switch (intent) {
            case "sweet" -> c.equals("Sweets") || c.equals("Ice cream") || m.tags().contains("sweet") || m.id().equals("th-shake");
            case "icecream" -> c.equals("Ice cream");
            case "cold" -> m.tags().contains("cold") || c.equals("Ice cream") || c.equals("Cold drinks");
            case "coffee" -> c.equals("Coffee");
            case "tea" -> c.equals("Tea");
            case "breakfast" -> c.equals("Bakery") || c.equals("Bites") || c.equals("Coffee") || c.equals("Tea");
            case "meal" -> c.equals("Mains");
            case "vegan" -> m.tags().contains("vegan");
            case "vegetarian" -> m.tags().contains("vegan") || m.tags().contains("vegetarian")
                    || !(m.tags().contains("chicken") || m.tags().contains("rice"));
            case "light" -> m.calories() < 400;
            case "chicken" -> m.tags().contains("chicken");
            case "soup" -> c.equals("Soups");
            case "taboon", "thalj", "zaytoun" -> m.brandId().equals(intent);
            default -> false;
        };
    }

    private static final Set<String> FILTERS = Set.of("vegan", "vegetarian", "light", "taboon", "thalj", "zaytoun");

    /** Items that fit the wish, best first. Kinds (sweet, coffee...) widen; diet and brand narrow. */
    public static List<MenuItem> candidates(List<MenuItem> menu, Wish w) {
        List<String> kinds = w.intents().stream().filter(i -> !FILTERS.contains(i)).toList();
        List<String> filters = w.intents().stream().filter(FILTERS::contains).toList();
        return menu.stream()
                .filter(m -> kinds.isEmpty() || kinds.stream().anyMatch(k -> matches(m, k)))
                .filter(m -> filters.stream().allMatch(f -> matches(m, f)))
                .filter(m -> w.budget() == null || m.price().multiply(BigDecimal.valueOf(w.people())).compareTo(w.budget()) <= 0)
                .sorted(Comparator.comparing((MenuItem m) -> !m.popular()).thenComparing(MenuItem::price))
                .toList();
    }

    /** Free-text search used by the AI's search_menu tool. */
    public static List<MenuItem> search(List<MenuItem> menu, String query, String brand, BigDecimal maxPrice) {
        List<MenuItem> base = menu.stream()
                .filter(m -> brand == null || brand.isBlank() || m.brandId().equals(brand))
                .filter(m -> maxPrice == null || m.price().compareTo(maxPrice) <= 0)
                .toList();
        if (query == null || query.isBlank()) return base;
        String q = query.toLowerCase(Locale.ROOT);
        List<MenuItem> byText = base.stream().filter(m -> (m.nameEn() + " " + m.nameAr() + " " + m.descriptionEn() + " "
                + m.descriptionAr() + " " + m.category() + " " + String.join(" ", m.tags())).toLowerCase(Locale.ROOT)
                .contains(q)).toList();
        if (!byText.isEmpty()) return byText;
        List<MenuItem> byIntent = candidates(base, read(query));
        return byIntent.isEmpty() ? base : byIntent;
    }

    /** Picks up to three different items that fit the budget, quantity = people. */
    public static LinkedHashMap<MenuItem, Integer> bag(List<MenuItem> menu, Wish w) {
        List<MenuItem> c = candidates(menu, w);
        if (c.isEmpty()) {
            // Widen the kind of dish, but never drop a diet or brand they asked for.
            Set<String> filters = new LinkedHashSet<>(w.intents());
            filters.retainAll(FILTERS);
            c = candidates(menu, new Wish(w.budget(), w.people(), filters));
        }
        LinkedHashMap<MenuItem, Integer> bag = new LinkedHashMap<>();
        BigDecimal left = w.budget();
        Set<String> categories = new HashSet<>();
        for (MenuItem m : c) {
            if (bag.size() == 3) break;
            BigDecimal cost = m.price().multiply(BigDecimal.valueOf(w.people()));
            if (left != null && cost.compareTo(left) > 0) continue;
            if (!categories.add(m.category()) && c.size() > 3) continue; // vary the picks
            bag.put(m, w.people());
            if (left != null) left = left.subtract(cost);
            if (left == null && bag.size() == 2) break;
        }
        return bag;
    }
}
