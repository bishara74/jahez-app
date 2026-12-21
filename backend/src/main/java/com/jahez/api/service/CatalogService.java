package com.jahez.api.service;

import com.jahez.api.model.Address;
import com.jahez.api.model.Branch;
import com.jahez.api.model.Driver;
import com.jahez.api.model.GeoPoint;
import com.jahez.api.model.Brand;
import com.jahez.api.model.MenuItem;
import com.jahez.api.model.Reward;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.util.List;
import java.util.Optional;

/** Static seed catalog. All names and brands are fictional. */
@Service
public class CatalogService {

    private final MenuAvailability availability;

    public CatalogService(MenuAvailability availability) {
        this.availability = availability;
    }

    private final List<Brand> brands = List.of(
            new Brand("taboon", "Taboon House", "بيت الطابون",
                    "Home-style meals, baked fresh", "أكل بيتي مخبوز طازج", "#A3243B", "🫓"),
            new Brand("thalj", "Thalj Creamery", "ثلج",
                    "Hand-churned ice cream & sweets", "بوظة وحلويات مصنوعة يدويًا", "#2F7F95", "🍨"),
            new Brand("zaytoun", "Zaytoun Café", "مقهى زيتون",
                    "Coffee, tea and light bites", "قهوة وشاي ووجبات خفيفة", "#5E7B3A", "☕"));

    private final List<MenuItem> items = List.of(
            item("tb-musakhan", "taboon", "Mains", "Musakhan Roll", "مسخن رول",
                    "Taboon bread, sumac onions and roast chicken", "خبز طابون وبصل بالسماق ودجاج مشوي",
                    "28", "🌯", 640, true, "chicken"),
            item("tb-maqluba", "taboon", "Mains", "Maqluba Bowl", "صحن مقلوبة",
                    "Upside-down rice with eggplant and cauliflower", "أرز مقلوب مع باذنجان وزهرة",
                    "34", "🍛", 720, true, "rice"),
            item("tb-manakish", "taboon", "Bakery", "Za'atar Manakish", "مناقيش زعتر",
                    "Stone-baked flatbread with za'atar and olive oil", "خبز مخبوز بالزعتر وزيت الزيتون",
                    "12", "🫓", 410, false, "vegetarian"),
            item("tb-falafel", "taboon", "Mains", "Falafel Plate", "صحن فلافل",
                    "Crispy falafel, hummus, pickles and salad", "فلافل مقرمشة وحمص ومخللات وسلطة",
                    "22", "🧆", 560, false, "vegan"),
            item("tb-fatteh", "taboon", "Mains", "Hummus Fatteh", "فتة حمص",
                    "Warm chickpeas, yogurt, toasted bread and pine nuts", "حمص دافئ ولبن وخبز محمص وصنوبر",
                    "24", "🥣", 590, false, "vegetarian"),
            item("tb-lentil", "taboon", "Soups", "Lentil Soup", "شوربة عدس",
                    "Red lentils with cumin and lemon", "عدس أحمر بالكمون والليمون",
                    "14", "🍲", 280, false, "vegan"),

            item("th-pistachio", "thalj", "Ice cream", "Pistachio Booza", "بوظة فستق",
                    "Stretchy mastic ice cream rolled in pistachio", "بوظة بالمستكة مغطاة بالفستق",
                    "16", "🍨", 320, true, "classic"),
            item("th-knafeh", "thalj", "Sweets", "Knafeh Nest", "عش كنافة",
                    "Crisp knafeh nest piled with pistachios and orange-blossom syrup", "عش كنافة مقرمش بالفستق الحلبي والقطر",
                    "18", "🧀", 450, true, "warm"),
            item("th-mango", "thalj", "Ice cream", "Mango Sorbet", "سوربيه مانجا",
                    "Dairy-free mango sorbet", "سوربيه مانجا بدون حليب",
                    "14", "🥭", 180, false, "vegan"),
            item("th-cone", "thalj", "Ice cream", "Double Cone", "كون دبل",
                    "Two scoops of your choice in a waffle cone", "كرتين من اختيارك بكون وافل",
                    "15", "🍦", 380, false, "classic"),
            item("th-shake", "thalj", "Drinks", "Date Milkshake", "ميلك شيك تمر",
                    "Medjool dates blended with vanilla ice cream", "تمر مجهول مع بوظة فانيلا",
                    "19", "🥤", 520, false, "cold"),
            item("th-waffle", "thalj", "Sweets", "Waffle Stack", "وافل",
                    "Belgian waffle, chocolate and strawberries", "وافل بلجيكي مع شوكولاتة وفراولة",
                    "22", "🧇", 610, false, "sweet"),

            item("zt-qahwa", "zaytoun", "Coffee", "Arabic Coffee", "قهوة عربية",
                    "Cardamom-spiced coffee, freshly ground", "قهوة بالهيل مطحونة طازجة",
                    "9", "☕", 10, true, "hot"),
            item("zt-latte", "zaytoun", "Coffee", "Rose Latte", "لاتيه ورد",
                    "Espresso, steamed milk and rose syrup", "إسبريسو وحليب وشراب ورد",
                    "16", "🌹", 190, true, "hot"),
            item("zt-mint", "zaytoun", "Tea", "Mint Tea", "شاي بالنعنع",
                    "Black tea with fresh mint leaves", "شاي أسود بأوراق النعنع الطازجة",
                    "8", "🍵", 40, false, "hot"),
            item("zt-lemonade", "zaytoun", "Cold drinks", "Lemon Mint", "ليمون ونعنع",
                    "Frozen lemonade with mint", "ليمونادة مثلجة بالنعنع",
                    "13", "🍋", 150, false, "cold"),
            item("zt-croissant", "zaytoun", "Bites", "Za'atar Croissant", "كرواسون زعتر",
                    "Butter croissant with za'atar and cheese", "كرواسون بالزبدة مع زعتر وجبنة",
                    "12", "🥐", 340, false, "bakery"),
            item("zt-cake", "zaytoun", "Bites", "Olive Oil Cake", "كيكة زيت الزيتون",
                    "Moist orange and olive oil cake", "كيكة برتقال وزيت زيتون طرية",
                    "14", "🍰", 360, false, "sweet"));

    private final List<Branch> branches = List.of(
            new Branch("bjl-old", "Beit Jala Old Town", "بيت جالا - البلدة القديمة", "Beit Jala",
                    new GeoPoint(31.714912, 35.187313)),
            new Branch("rmh-center", "Ramallah Center", "رام الله - المركز", "Ramallah",
                    new GeoPoint(31.9040, 35.2042)),
            new Branch("bth-old", "Bethlehem Old City", "بيت لحم - البلدة القديمة", "Bethlehem",
                    new GeoPoint(31.7046, 35.2071)),
            new Branch("nbl-rafidia", "Nablus Rafidia", "نابلس - رفيديا", "Nablus",
                    new GeoPoint(32.2238, 35.2405)));

    // Delivery addresses around Beit Jala, snapped to the nearest road on OpenStreetMap.
    private final List<Address> addresses = List.of(
            new Address("home", "Home", "البيت", "Al-Madares Street, Beit Jala", "شارع المدارس، بيت جالا",
                    "Beit Jala", new GeoPoint(31.711475, 35.193965)),
            new Address("work", "Work", "الشغل", "Near Beit Jala Hospital", "قرب مستشفى بيت جالا",
                    "Beit Jala", new GeoPoint(31.710666, 35.197654)),
            new Address("family", "Family", "بيت الأهل", "Talitha Kumi, Beit Jala", "طاليثا قومي، بيت جالا",
                    "Beit Jala", new GeoPoint(31.716184, 35.176338)));

    private final List<Driver> drivers = List.of(
            new Driver("Omar", "عمر", "Scooter", "سكوتر", "J-482", 4.9),
            new Driver("Rami", "رامي", "Scooter", "سكوتر", "J-317", 4.8),
            new Driver("Yousef", "يوسف", "Car", "سيارة", "J-905", 4.9));

    private final List<Reward> rewards = List.of(
            new Reward("rw-coffee", "Free Arabic Coffee", "قهوة عربية مجانية", 400, "☕"),
            new Reward("rw-scoop", "Free Booza Scoop", "كرة بوظة مجانية", 600, "🍨"),
            new Reward("rw-manakish", "Free Manakish", "مناقيش مجانية", 800, "🫓"),
            new Reward("rw-meal", "Free Main Dish", "طبق رئيسي مجاني", 2000, "🍛"));

    private static MenuItem item(String id, String brand, String category, String nameEn, String nameAr,
                                 String descEn, String descAr, String price, String emoji, int kcal,
                                 boolean popular, String tag) {
        return new MenuItem(id, brand, category, nameEn, nameAr, descEn, descAr, new BigDecimal(price),
                emoji, kcal, popular, List.of(tag));
    }

    public List<Brand> brands() { return brands; }

    public List<MenuItem> menu(String brandId) {
        var out = availability.soldOut();
        return items.stream()
                .filter(i -> brandId == null || brandId.isBlank() || i.brandId().equals(brandId))
                .map(i -> out.contains(i.id()) ? i.withSoldOut(true) : i)
                .toList();
    }

    public Optional<MenuItem> item(String id) {
        return items.stream().filter(i -> i.id().equals(id)).findFirst()
                .map(i -> availability.soldOut().contains(i.id()) ? i.withSoldOut(true) : i);
    }

    public List<Branch> branches() { return branches; }

    public boolean branchExists(String id) {
        return branches.stream().anyMatch(b -> b.id().equals(id));
    }

    public Optional<Branch> branch(String id) {
        return branches.stream().filter(b -> b.id().equals(id)).findFirst();
    }

    public List<Address> addresses() { return addresses; }

    public Optional<Address> address(String id) {
        return addresses.stream().filter(a -> a.id().equals(id)).findFirst();
    }

    /** Assigns a driver deterministically so the same order always shows the same person. */
    public Driver driverFor(String orderId) {
        return drivers.get(Math.floorMod(orderId.hashCode(), drivers.size()));
    }

    public List<Reward> rewards() { return rewards; }

    public Optional<Reward> reward(String id) {
        return rewards.stream().filter(r -> r.id().equals(id)).findFirst();
    }
}
