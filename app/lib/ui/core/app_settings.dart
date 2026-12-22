import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Holds the chosen language and remembers it on this device. Arabic switches the whole app to right-to-left.
class AppSettings extends ChangeNotifier {
  AppSettings() {
    _restore();
  }

  static const _key = 'jahez.language';
  bool _chosen = false;

  Future<void> _restore() async {
    try {
      final saved = (await SharedPreferences.getInstance()).getString(_key);
      if (saved != 'ar' || _chosen) return;
      _locale = const Locale('ar');
      notifyListeners();
    } catch (_) {
      // No storage (private browsing, tests): start in English.
    }
  }

  Locale _locale = const Locale('en');
  Locale get locale => _locale;
  bool get isArabic => _locale.languageCode == 'ar';

  void toggleLanguage() {
    _locale = isArabic ? const Locale('en') : const Locale('ar');
    _chosen = true;
    notifyListeners();
    _save();
  }

  Future<void> _save() async {
    try {
      await (await SharedPreferences.getInstance()).setString(_key, _locale.languageCode);
    } catch (_) {}
  }
}

/// Picks the English or Arabic field of a bilingual model.
extension Bilingual on BuildContext {
  bool get isArabic => Localizations.localeOf(this).languageCode == 'ar';
  String tr(String en, String ar) => isArabic ? ar : en;
}

/// The app shows prices and points with 0-9 in both languages; dates follow suit.
String westernDigits(String s) =>
    s.replaceAllMapped(RegExp('[٠-٩]'), (m) => String.fromCharCode(m[0]!.codeUnitAt(0) - 0x660 + 0x30));

String shekels(double v) => '₪${v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2)}';
