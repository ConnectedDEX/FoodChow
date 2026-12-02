import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// App palette. `bg`, `surface`, `surfaceHigh`, `text`, `muted` and `lime`
/// follow the active theme ([dark] is set once per rebuild by the app root).
/// Everything else is the same in both modes (pastel cards keep dark text).
class AppColors {
  /// True while the dark palette is active.
  static bool dark = true;

  static Color get bg => dark ? const Color(0xFF131A16) : const Color(0xFFF3F5EF);
  static Color get surface =>
      dark ? const Color(0xFF1D2722) : const Color(0xFFFFFFFF);
  static Color get surfaceHigh =>
      dark ? const Color(0xFF28342E) : const Color(0xFFE5EAE1);
  static Color get lime =>
      dark ? const Color(0xFF8DCB6C) : const Color(0xFF63B043);
  static Color get text =>
      dark ? const Color(0xFFF3F6F1) : const Color(0xFF17201B);
  static Color get muted =>
      dark ? const Color(0xFF93A19A) : const Color(0xFF68766E);

  static const yellow = Color(0xFFFFC845);
  static const danger = Color(0xFFFF7A6B);
  static const ink = Color(0xFF17201B);
  static const veg = Color(0xFF3DAA4B);
  static const nonVeg = Color(0xFFD9473B);

  /// Used for cards when a dish has no photo (or while the photo's colour
  /// is still being read).
  static const fallbackBases = <Color>[
    Color(0xFFE8788A),
    Color(0xFF9CCB5C),
    Color(0xFFF5A15A),
    Color(0xFF9D8BE3),
    Color(0xFF5DB7E6),
    Color(0xFFE4BA4F),
  ];
}

/// A set of colours derived from ONE food photo, so the card / hero
/// background always matches the dish.
class FoodTint {
  const FoodTint({
    required this.card,
    required this.hero,
    required this.heroDeep,
  });

  final Color card; // light pastel for grid cards
  final Color hero; // richer colour for the detail header
  final Color heroDeep; // slightly darker, for the giant background text

  factory FoodTint.fromBase(Color base) {
    final hsl = HSLColor.fromColor(base);
    Color make(double s, double l) =>
        HSLColor.fromAHSL(1, hsl.hue, s, l).toColor();
    final sCard = hsl.saturation.clamp(0.38, 0.62).toDouble();
    final sHero = hsl.saturation.clamp(0.35, 0.55).toDouble();
    return FoodTint(
      card: make(sCard, 0.79),
      hero: make(sHero, 0.62),
      heroDeep: make(sHero, 0.54),
    );
  }

  factory FoodTint.fallback(int seed) => FoodTint.fromBase(
      AppColors.fallbackBases[seed.abs() % AppColors.fallbackBases.length]);
}

class AppText {
  /// Condensed bold display face, close to the reference design.
  static TextStyle display(double size, {Color? color, double height = 1.05}) =>
      GoogleFonts.anton(
          fontSize: size,
          color: color ?? AppColors.text,
          height: height,
          letterSpacing: 0.3);

  static TextStyle body(double size,
          {FontWeight weight = FontWeight.w500,
          Color? color,
          double? height}) =>
      GoogleFonts.dmSans(
          fontSize: size,
          fontWeight: weight,
          color: color ?? AppColors.text,
          height: height);
}

ThemeData buildAppTheme(bool dark) {
  final base = ThemeData(
    brightness: dark ? Brightness.dark : Brightness.light,
    useMaterial3: true,
    scaffoldBackgroundColor: AppColors.bg,
    colorScheme: (dark ? const ColorScheme.dark() : const ColorScheme.light())
        .copyWith(
      primary: AppColors.lime,
      onPrimary: AppColors.ink,
      surface: AppColors.surface,
      error: AppColors.danger,
    ),
  );
  return base.copyWith(
    textTheme: GoogleFonts.dmSansTextTheme(base.textTheme)
        .apply(bodyColor: AppColors.text, displayColor: AppColors.text),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: dark ? AppColors.surfaceHigh : AppColors.ink,
      contentTextStyle: AppText.body(14, color: Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      hintStyle: AppText.body(14, color: AppColors.muted),
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide(color: AppColors.lime, width: 1.4),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: AppColors.danger, width: 1.2),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: AppColors.danger, width: 1.4),
      ),
    ),
  );
}
