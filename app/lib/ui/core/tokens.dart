import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Design tokens. The palette comes from the subject: olive groves (ink),
/// ground sumac (accent), Jerusalem limestone (background), saffron (points)
/// and the red, green and gold threads of Palestinian tatreez embroidery.
abstract final class Sumac {
  static const ink = Color(0xFF17301F);
  static const inkSoft = Color(0xFF2B4A35);
  static const sumac = Color(0xFFA3243B);
  static const limestone = Color(0xFFEEF0E8);
  static const saffron = Color(0xFFE0A526);
  static const sage = Color(0xFF8FA58A);
  static const muted = Color(0xFF56665B);
  static const line = Color(0xFFD6DBCF);
  static const surface = Color(0xFFFFFFFF);

  static const radiusLg = 28.0;
  static const radiusMd = 18.0;
  static const radiusSm = 12.0;

  static TextStyle display(double size, {Color color = ink, FontWeight weight = FontWeight.w600}) =>
      GoogleFonts.reemKufi(fontSize: size, color: color, fontWeight: weight, height: 1.15);

  static Color brandColor(String hex) => Color(int.parse('FF${hex.replaceFirst('#', '')}', radix: 16));

  /// Durations collapse to zero when the OS asks for reduced motion.
  static Duration motion(BuildContext context, int ms) =>
      MediaQuery.maybeDisableAnimationsOf(context) == true ? Duration.zero : Duration(milliseconds: ms);
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: Sumac.ink,
      primary: Sumac.ink,
      secondary: Sumac.sumac,
      tertiary: Sumac.saffron,
      surface: Sumac.surface,
    ),
    scaffoldBackgroundColor: Sumac.limestone,
  );
  final text = GoogleFonts.ibmPlexSansArabicTextTheme(base.textTheme)
      .apply(bodyColor: Sumac.ink, displayColor: Sumac.ink);
  return base.copyWith(
    textTheme: text,
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Sumac.sumac,
        foregroundColor: Colors.white,
        minimumSize: const Size(48, 52),
        textStyle: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Sumac.radiusMd)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Sumac.surface,
      indicatorColor: Sumac.ink.withValues(alpha: 0.10),
      labelTextStyle: WidgetStatePropertyAll(text.labelMedium),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Sumac.ink,
      contentTextStyle: text.bodyMedium?.copyWith(color: Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Sumac.radiusSm)),
    ),
  );
}
