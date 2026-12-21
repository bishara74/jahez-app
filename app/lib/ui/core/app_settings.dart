import 'package:material_ui/material_ui.dart';

/// Holds the chosen language. Arabic switches the whole app to right-to-left.
class AppSettings extends ChangeNotifier {
  Locale _locale = const Locale('en');
  Locale get locale => _locale;
  bool get isArabic => _locale.languageCode == 'ar';

  void toggleLanguage() {
    _locale = isArabic ? const Locale('en') : const Locale('ar');
    notifyListeners();
  }
}

/// Picks the English or Arabic field of a bilingual model.
extension Bilingual on BuildContext {
  bool get isArabic => Localizations.localeOf(this).languageCode == 'ar';
  String tr(String en, String ar) => isArabic ? ar : en;
}

String shekels(double v) => '₪${v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2)}';
