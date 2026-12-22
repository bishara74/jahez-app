import 'package:material_ui/material_ui.dart';

/// Design tokens. The palette comes from the subject: olive groves (ink),
/// pomegranate (accent), Jerusalem limestone (background), saffron (points)
/// and the red, green and gold threads of Palestinian tatreez embroidery.
abstract final class Jz {
  static const ink = Color(0xFF17301F);
  static const inkSoft = Color(0xFF2B4A35);
  static const pomegranate = Color(0xFFA3243B);
  static const limestone = Color(0xFFEEF0E8);
  static const saffron = Color(0xFFE0A526);
  static const sage = Color(0xFF8FA58A);
  static const muted = Color(0xFF56665B);
  static const line = Color(0xFFD6DBCF);
  static const surface = Color(0xFFFFFFFF);

  /// Saffron dark enough to read as text on limestone or white (saffron itself is for marks and fills).
  static const saffronText = Color(0xFF7A5200);

  /// Edges of controls that must be seen, such as an empty radio button or star (3:1 on white).
  static const outline = Color(0xFF7B8A7F);

  /// A selected or pressed area on limestone.
  static const tint = Color(0xFFDDE2D7);

  static const radiusLg = 24.0;
  static const radiusMd = 16.0;
  static const radiusSm = 12.0;

  static const _body = 'JahezSans';

  /// Headings. Reem Kufi has no shekel sign or arrows, so those come from the body face.
  static TextStyle display(double size, {Color color = ink, FontWeight weight = FontWeight.w600}) => TextStyle(
    fontFamily: 'ReemKufi',
    fontFamilyFallback: const [_body],
    fontSize: size,
    color: color,
    fontWeight: weight,
    letterSpacing: 0,
    wordSpacing: size * 0.1, // its space is narrow enough for words to run together
    height: 1.15,
  );

  static Color brandColor(String hex) => Color(int.parse('FF${hex.replaceFirst('#', '')}', radix: 16));

  /// Durations collapse to zero when the OS asks for reduced motion.
  static Duration motion(BuildContext context, int ms) =>
      MediaQuery.maybeDisableAnimationsOf(context) == true ? Duration.zero : Duration(milliseconds: ms);
}

/// A ring around the control that has keyboard focus, otherwise [rest].
WidgetStateProperty<BorderSide?> _focusRing([BorderSide? rest]) => WidgetStateProperty.resolveWith(
  (states) => states.contains(WidgetState.focused)
      ? const BorderSide(color: Jz.saffron, width: 3, strokeAlign: BorderSide.strokeAlignOutside)
      : rest,
);

TextTheme _tight(TextTheme t) {
  TextStyle? z(TextStyle? s) => s?.copyWith(letterSpacing: 0);
  return TextTheme(
    displayLarge: z(t.displayLarge),
    displayMedium: z(t.displayMedium),
    displaySmall: z(t.displaySmall),
    headlineLarge: z(t.headlineLarge),
    headlineMedium: z(t.headlineMedium),
    headlineSmall: z(t.headlineSmall),
    titleLarge: z(t.titleLarge),
    titleMedium: z(t.titleMedium),
    titleSmall: z(t.titleSmall),
    bodyLarge: z(t.bodyLarge),
    bodyMedium: z(t.bodyMedium),
    bodySmall: z(t.bodySmall),
    labelLarge: z(t.labelLarge),
    labelMedium: z(t.labelMedium),
    labelSmall: z(t.labelSmall),
  );
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: Jz._body,
    colorScheme: ColorScheme.fromSeed(seedColor: Jz.ink).copyWith(
      primary: Jz.ink,
      onPrimary: Colors.white,
      secondary: Jz.pomegranate,
      tertiary: Jz.saffron,
      error: Jz.pomegranate,
      surface: Jz.surface,
      onSurface: Jz.ink,
      onSurfaceVariant: Jz.muted,
      // The generated tones are mint; these keep every Material surface in the palette.
      primaryContainer: Jz.tint,
      onPrimaryContainer: Jz.ink,
      secondaryContainer: Jz.tint,
      onSecondaryContainer: Jz.ink,
      surfaceContainerLowest: Jz.surface,
      surfaceContainerLow: Jz.surface,
      surfaceContainer: Jz.surface,
      surfaceContainerHigh: Jz.limestone,
      surfaceContainerHighest: Jz.tint,
      surfaceTint: Colors.transparent,
      outline: Jz.outline,
      outlineVariant: Jz.line,
    ),
    scaffoldBackgroundColor: Jz.limestone,
    focusColor: Jz.saffron.withValues(alpha: 0.32),
  );
  // Material spaces letters out; that loosens English and pulls joined Arabic letters apart.
  final text = _tight(base.textTheme.apply(bodyColor: Jz.ink, displayColor: Jz.ink));
  // Component themes are used as they are, without the sizes Theme.of() fills in later, so they name their own.
  TextStyle? sized(double size, [FontWeight weight = FontWeight.w400]) =>
      text.bodyMedium?.copyWith(fontSize: size, fontWeight: weight);
  final label = sized(16, FontWeight.w600);
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(Jz.radiusSm));
  OutlineInputBorder field(Color color, [double width = 1]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(Jz.radiusSm),
    borderSide: BorderSide(color: color, width: width),
  );
  return base.copyWith(
    textTheme: text,
    appBarTheme: const AppBarTheme(
      backgroundColor: Jz.limestone,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      foregroundColor: Jz.ink,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Jz.pomegranate,
        foregroundColor: Colors.white,
        minimumSize: const Size(48, 52),
        textStyle: label,
        shape: shape,
      ).copyWith(side: _focusRing()),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Jz.ink,
        backgroundColor: Jz.surface,
        minimumSize: const Size(48, 48),
        textStyle: label,
        shape: shape,
      ).copyWith(side: _focusRing(const BorderSide(color: Jz.outline))),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: Jz.ink,
        minimumSize: const Size(48, 48),
        textStyle: sized(16, FontWeight.w600),
        shape: shape,
      ).copyWith(side: _focusRing()),
    ),
    iconButtonTheme: IconButtonThemeData(style: ButtonStyle(side: _focusRing())),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        shape: WidgetStatePropertyAll(shape),
        side: const WidgetStatePropertyAll(BorderSide(color: Jz.outline)),
        textStyle: WidgetStatePropertyAll(sized(14, FontWeight.w500)),
        backgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Jz.ink : Jz.surface),
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Colors.white : Jz.ink,
        ),
      ),
    ),
    // One kind of text field everywhere: white, a visible edge, ink when focused.
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: Jz.surface,
      hintStyle: sized(16)?.copyWith(color: Jz.muted),
      labelStyle: sized(16)?.copyWith(color: Jz.muted),
      errorMaxLines: 3,
      border: field(Jz.outline),
      enabledBorder: field(Jz.outline),
      focusedBorder: field(Jz.ink, 2),
      errorBorder: field(Jz.pomegranate),
      focusedErrorBorder: field(Jz.pomegranate, 2),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Jz.surface,
      indicatorColor: Jz.tint,
      labelTextStyle: WidgetStatePropertyAll(sized(12, FontWeight.w500)),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: Jz.surface,
      indicatorColor: Jz.tint,
      selectedLabelTextStyle: sized(12, FontWeight.w600),
      unselectedLabelTextStyle: sized(12, FontWeight.w500),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Jz.ink,
      contentTextStyle: sized(14)?.copyWith(color: Colors.white),
      shape: shape,
    ),
  );
}
