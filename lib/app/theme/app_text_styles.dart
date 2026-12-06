import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Typography for E-Presensi.
///
/// - Headings (display / headline / title): **Lexend**
/// - Body and labels: **Source Sans 3**
///
/// Font files are bundled in `assets/google_fonts/` and resolved by the
/// `google_fonts` package, so no network is needed at runtime.
///
/// Screens should read styles from `Theme.of(context).textTheme` and pick the
/// role whose weight they need, instead of overriding `fontWeight` with
/// `copyWith` (each weight is a separate font file; overriding the weight of a
/// role makes the engine synthesize it).
class AppTextStyles {
  // Headings — Lexend ---------------------------------------------------------

  static TextStyle get headlineLarge => GoogleFonts.lexend(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 1.25,
    letterSpacing: -0.2,
  );

  static TextStyle get headlineMedium => GoogleFonts.lexend(
    fontSize: 24,
    fontWeight: FontWeight.w600,
    height: 1.25,
    letterSpacing: -0.1,
  );

  static TextStyle get headlineSmall => GoogleFonts.lexend(
    fontSize: 22,
    fontWeight: FontWeight.w600,
    height: 1.3,
  );

  static TextStyle get titleLarge => GoogleFonts.lexend(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    height: 1.3,
  );

  static TextStyle get titleMedium => GoogleFonts.lexend(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    height: 1.3,
  );

  static TextStyle get titleSmall => GoogleFonts.lexend(
    fontSize: 16,
    fontWeight: FontWeight.w500,
    height: 1.35,
  );

  // Body — Source Sans 3 ------------------------------------------------------

  static TextStyle get bodyLarge => GoogleFonts.sourceSans3(
    fontSize: 16,
    fontWeight: FontWeight.w400,
    height: 1.45,
  );

  static TextStyle get bodyMedium => GoogleFonts.sourceSans3(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.45,
  );

  static TextStyle get bodySmall => GoogleFonts.sourceSans3(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.4,
  );

  // Labels — Source Sans 3 ----------------------------------------------------

  /// Buttons, emphasized list titles.
  static TextStyle get labelLarge => GoogleFonts.sourceSans3(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.3,
    letterSpacing: 0.1,
  );

  /// Chips, navigation labels, form labels.
  static TextStyle get labelMedium => GoogleFonts.sourceSans3(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    height: 1.3,
    letterSpacing: 0.2,
  );

  /// Status badges, metadata, captions. Minimum text size in the app.
  static TextStyle get labelSmall => GoogleFonts.sourceSans3(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    height: 1.3,
    letterSpacing: 0.3,
  );

  /// Complete [TextTheme] with brand colors applied.
  static TextTheme get textTheme {
    final base = TextTheme(
      // Display roles are not used on phones; mapped to headline sizes so any
      // stray usage stays on-brand.
      displayLarge: headlineLarge,
      displayMedium: headlineLarge,
      displaySmall: headlineMedium,
      headlineLarge: headlineLarge,
      headlineMedium: headlineMedium,
      headlineSmall: headlineSmall,
      titleLarge: titleLarge,
      titleMedium: titleMedium,
      titleSmall: titleSmall,
      bodyLarge: bodyLarge,
      bodyMedium: bodyMedium,
      bodySmall: bodySmall,
      labelLarge: labelLarge,
      labelMedium: labelMedium,
      labelSmall: labelSmall,
    );

    return base.apply(
      displayColor: AppColors.primaryNavy,
      bodyColor: AppColors.textPrimary,
    );
  }
}
