import '../models/models.dart';

/// Dart copy of the backend's MenuRules and rule-based picks, so the offline demo
/// still answers the assistant and shows picks when no server is reachable.
class AiRules {
  AiRules._();

  static const _intents = <String, List<String>>{
    'sweet': ['sweet', 'dessert', 'sugar', 'treat', 'حلو', 'حلى', 'تحلاية', 'تحلية', 'سكر'],
    'icecream': ['ice cream', 'icecream', 'booza', 'gelato', 'sorbet', 'بوظة', 'بوظه', 'ايس كريم', 'آيس كريم'],
    'cold': ['cold', 'refresh', 'hot day', 'chill', 'بارد', 'منعش', 'شوب', 'حر'],
    'coffee': ['coffee', 'latte', 'espresso', 'caffeine', 'قهوة', 'قهوه', 'لاتيه'],
    'tea': ['tea', 'شاي'],
    'breakfast': ['breakfast', 'morning', 'فطور', 'ترويقة', 'صباح'],
    'meal': ['hungry', 'meal', 'lunch', 'dinner', 'filling', 'جوعان', 'جوعانة', 'غدا', 'عشا', 'وجبة', 'أكلة', 'اكلة'],
    'vegan': ['vegan', 'plant', 'نباتي'],
    'vegetarian': ['vegetarian', 'veggie', 'no meat', 'بدون لحم', 'نباتي'],
    'light': ['light', 'healthy', 'diet', 'low cal', 'خفيف', 'صحي', 'دايت'],
    'chicken': ['chicken', 'دجاج', 'جاج'],
    'soup': ['soup', 'شوربة', 'شوربه'],
    'taboon': ['taboon', 'طابون'],
    'thalj': ['thalj', 'creamery', 'ثلج'],
    'zaytoun': ['zaytoun', 'café', 'cafe', 'زيتون', 'كافيه'],
  };
  static const _filters = {'vegan', 'vegetarian', 'light', 'taboon', 'thalj', 'zaytoun'};

  static final _budget = RegExp(
    r'(?:under|below|less than|max|up to|budget|within|أقل من|اقل من|تحت|بحدود|حدود|ب)\s*₪?\s*(\d{1,4})|(\d{1,4})\s*(?:₪|nis|ils|shekels?|شيكل|شواكل)',
    caseSensitive: false,
  );
  static final _people = RegExp(
    r'(?:for|ل|لـ)\s*(\d{1,2})\s*(?:people|persons|of us|اشخاص|أشخاص|نفر|انفار)?|(\d{1,2})\s*(?:people|persons|اشخاص|أشخاص|نفر)',
    caseSensitive: false,
  );

  static bool _matches(MenuItem m, String intent) {
    final c = m.category;
    return switch (intent) {
      'sweet' => c == 'Sweets' || c == 'Ice cream' || m.tags.contains('sweet') || m.id == 'th-shake',
      'icecream' => c == 'Ice cream',
      'cold' => m.tags.contains('cold') || c == 'Ice cream' || c == 'Cold drinks',
      'coffee' => c == 'Coffee',
      'tea' => c == 'Tea',
      'breakfast' => c == 'Bakery' || c == 'Bites' || c == 'Coffee' || c == 'Tea',
      'meal' => c == 'Mains',
      'vegan' => m.tags.contains('vegan'),
      'vegetarian' =>
        m.tags.contains('vegan') ||
            m.tags.contains('vegetarian') ||
            !(m.tags.contains('chicken') || m.tags.contains('rice')),
      'light' => m.calories < 400,
      'chicken' => m.tags.contains('chicken'),
      'soup' => c == 'Soups',
      'taboon' || 'thalj' || 'zaytoun' => m.brandId == intent,
      _ => false,
    };
  }

  static ChatReply chat(List<MenuItem> menu, String text, String locale) {
    // Arabic-Indic digits (٠-٩, ۰-۹) count as numbers too.
    final t = text.toLowerCase().replaceAllMapped(RegExp('[\u0660-\u0669\u06F0-\u06F9]'), (m) {
      final c = m[0]!.codeUnitAt(0);
      return '${c >= 0x06F0 ? c - 0x06F0 : c - 0x0660}';
    });
    double? budget;
    final b = _budget.firstMatch(t);
    if (b != null) budget = double.parse(b.group(1) ?? b.group(2)!);
    var people = 1;
    for (final p in _people.allMatches(t)) {
      final v = int.parse(p.group(1) ?? p.group(2)!);
      if (budget == null || v != budget.toInt()) people = v.clamp(1, 6);
    }
    final intents = [
      for (final e in _intents.entries)
        if (e.value.any(t.contains)) e.key,
    ];
    final kinds = intents.where((i) => !_filters.contains(i)).toList();
    final filters = intents.where(_filters.contains).toList();

    List<MenuItem> candidates(List<String> kinds) {
      final list = menu
          .where((m) => kinds.isEmpty || kinds.any((k) => _matches(m, k)))
          .where((m) => filters.every((f) => _matches(m, f)))
          .where((m) => budget == null || m.price * people <= budget)
          .toList();
      list.sort((a, b) => a.popular != b.popular ? (a.popular ? -1 : 1) : a.price.compareTo(b.price));
      return list;
    }

    var c = candidates(kinds);
    if (c.isEmpty) c = candidates(const []);
    final bag = <MenuItem>[];
    var left = budget;
    final categories = <String>{};
    for (final m in c) {
      if (bag.length == 3) break;
      final cost = m.price * people;
      if (left != null && cost > left) continue;
      if (!categories.add(m.category) && c.length > 3) continue;
      bag.add(m);
      if (left != null) left -= cost;
      if (left == null && bag.length == 2) break;
    }
    final ar = locale == 'ar' || RegExp(r'[\u0600-\u06FF]').hasMatch(text);
    if (bag.isEmpty) {
      return ChatReply(
        text: ar
            ? 'ما لقيت إشي بهالميزانية. جرّب ميزانية أعلى شوي؟'
            : "I couldn't find anything in that budget. Want to try a little higher?",
        items: const [],
        source: 'rules',
      );
    }
    final total = bag.fold<double>(0, (s, m) => s + m.price * people);
    final totalText = total == total.roundToDouble() ? total.toInt().toString() : total.toStringAsFixed(2);
    final names = bag.map((m) => ar ? m.nameAr : m.nameEn).join(ar ? ' و' : ' and ');
    final forPeople = people > 1 ? (ar ? ' لـ$people أشخاص' : ' for $people') : '';
    return ChatReply(
      text: ar
          ? 'شو رأيك بـ$names$forPeople؟ المجموع ₪$totalText.'
          : "How about $names$forPeople? That's ₪$totalText together.",
      items: [for (final m in bag) CartLineRequest(m.id, people)],
      source: 'rules',
    );
  }

  static String daypart(int hour) {
    if (hour >= 5 && hour < 11) return 'morning';
    if (hour >= 11 && hour < 16) return 'midday';
    if (hour >= 16 && hour < 19) return 'afternoon';
    return 'evening';
  }

  static Picks picks(int hour, List<Order> past) {
    final part = daypart(hour % 24);
    final picks = switch (part) {
      'morning' => [
        const Pick('zt-qahwa', 'Cardamom coffee to start the day', 'قهوة بالهيل لبداية اليوم'),
        const Pick('tb-manakish', "Warm za'atar, straight from the taboon", 'زعتر سخن من الطابون'),
        const Pick('zt-croissant', 'A flaky bite on the way out', 'لقمة طرية وانت طالع'),
      ],
      'midday' => [
        const Pick('tb-musakhan', 'Our most loved lunch', 'أكثر غدا بنحبوه الناس'),
        const Pick('tb-maqluba', 'Flipped fresh at the table', 'مقلوبة مقلوبة عالطاولة'),
        const Pick('zt-lemonade', 'Lemon and mint for the heat', 'ليمون ونعنع لحر الظهر'),
      ],
      'afternoon' => [
        const Pick('th-knafeh', "The 4 o'clock sweet craving", 'لزوم حلو العصر'),
        const Pick('th-pistachio', 'Stretchy booza with real pistachio', 'بوظة بالفستق الحلبي'),
        const Pick('zt-latte', 'Rose latte with your sweets', 'لاتيه بالورد مع الحلو'),
      ],
      _ => [
        const Pick('tb-falafel', 'A light dinner that still fills you', 'عشا خفيف وبشبّع'),
        const Pick('th-pistachio', 'A scoop before bed', 'كرة بوظة قبل النوم'),
        const Pick('zt-mint', 'Mint tea to end the day', 'شاي بالنعنع لآخر اليوم'),
      ],
    };
    final counts = <String, int>{};
    for (final o in past) {
      for (final l in o.lines) {
        counts[l.menuItemId] = (counts[l.menuItemId] ?? 0) + l.quantity;
      }
    }
    if (counts.isNotEmpty) {
      final fav = counts.entries.reduce((a, b) => b.value > a.value ? b : a).key;
      picks.removeWhere((p) => p.menuItemId == fav);
      picks.insert(0, Pick(fav, 'Your usual, one tap away', 'طلبك المعتاد بكبسة'));
      while (picks.length > 3) {
        picks.removeLast();
      }
    }
    final (en, ar) = switch (part) {
      'morning' => ('Good morning picks', 'صباحك سكر'),
      'midday' => ('Lunch, sorted', 'الغدا جاهز'),
      'afternoon' => ('Something for the afternoon', 'لزوم العصرية'),
      _ => ("Tonight's picks", 'اختيارات الليلة'),
    };
    return Picks(titleEn: en, titleAr: ar, items: picks, source: 'rules');
  }

  /// Same wording as the backend's DriverUpdates templates.
  static Bilingual? driverUpdate(
    OrderStatus status,
    double progress,
    Driver d,
    Branch branch,
    Address address,
    StreetName? street,
  ) {
    switch (status) {
      case OrderStatus.delivered:
        return const Bilingual('Delivered. Enjoy your meal!', 'وصل الطلب. صحتين وعافية!');
      case OrderStatus.outForDelivery:
        if (progress < 0.08) {
          return Bilingual(
            '${d.nameEn} just left ${branch.nameEn} with your order.',
            '${d.nameAr} طلع من ${branch.nameAr} ومعه طلبك.',
          );
        }
        if (progress > 0.85) {
          return street == null
              ? Bilingual('${d.nameEn} is almost at your door.', '${d.nameAr} قرّب يوصل لبابك.')
              : Bilingual(
                  '${d.nameEn} is on ${street.en}, almost at your door.',
                  '${d.nameAr} في ${street.ar}، قرّب يوصل لبابك.',
                );
        }
        return street == null
            ? Bilingual(
                '${d.nameEn} is on the way to ${address.labelEn.toLowerCase()}.',
                '${d.nameAr} بالطريق لـ${address.labelAr}.',
              )
            : Bilingual('${d.nameEn} is on ${street.en}, heading your way.', '${d.nameAr} في ${street.ar} وجاي عليك.');
      default:
        return null;
    }
  }
}
