import 'package:flutter/material.dart';

/// Raw color tokens for E-Presensi.
///
/// Source of truth: `design-system/e-presensi/MASTER.md`.
/// Screens should prefer semantic access through the theme
/// (`Theme.of(context).colorScheme` and `AppStatusColors.of(context)`);
/// these constants exist to build the theme and for legacy call sites.
class AppColors {
  // ---------------------------------------------------------------------------
  // Brand
  // ---------------------------------------------------------------------------

  /// Blue of the Pertamina logo. Primary actions and active states.
  static const Color primary = Color(0xFF086DB5);

  /// Pressed/hover variant of [primary].
  static const Color primaryDark = Color(0xFF064F84);

  /// Tinted surface for selected states and brand highlights.
  static const Color primarySoft = Color(0xFFE2F0FA);

  /// Text/icons placed on [primarySoft].
  static const Color onPrimarySoft = Color(0xFF0A3A5E);

  /// Near-black ink. Headings, icons, secondary actions.
  static const Color ink = Color(0xFF161B26);

  /// Tinted surface for icon containers, selected segments and the pressed
  /// state of secondary buttons.
  static const Color inkSoft = Color(0xFFE6E9F0);

  // ---------------------------------------------------------------------------
  // Neutrals
  // ---------------------------------------------------------------------------

  /// Page background, under the top wash (see `AppBackdrop`).
  static const Color background = Color(0xFFF5F6FA);

  /// Cards, sheets, dialogs, inputs and the floating navigation bar.
  static const Color card = Color(0xFFFFFFFF);

  /// Soft color wash at the top of every page.
  static const Color washMint = Color(0xFFD3F5E4);
  static const Color washSky = Color(0xFFC6DFFB);

  /// [background] at zero opacity, to fade the wash out.
  static const Color backgroundClear = Color(0x00F5F6FA);

  /// Second color of the round "Presensi" button gradient (5:1 with white).
  static const Color accentTeal = Color(0xFF0B7F86);

  /// Filled areas inside a card (neutral pills, skeletons).
  static const Color surfaceMuted = Color(0xFFEDEFF5);

  /// Body text. 17:1 on white.
  static const Color textPrimary = Color(0xFF161B26);

  /// Secondary/supporting text. 6.5:1 on white, 6:1 on [background].
  static const Color textMuted = Color(0xFF565E6E);

  /// Input hints and disabled labels (4.8:1 on [disabledFill]). Use
  /// [textMuted] for supporting text.
  static const Color textSecondary = Color(0xFF5C6473);

  /// Fill of disabled primary buttons.
  static const Color disabledFill = Color(0xFFE4E7EE);

  /// Interactive boundaries (input borders, outlined buttons). 3.3:1 on white.
  static const Color outline = Color(0xFF858D9C);

  /// Dividers and card borders (decorative, non-interactive).
  static const Color border = Color(0xFFE6E9F0);

  static const Color shadow = Color(0x14000000);
  static const Color scrim = Color(0x66000000);
  static const Color transparent = Color(0x00000000);
  static const Color black = Color(0xFF000000);
  static const Color whitePrimary = card;
  static const Color whiteDisabled = Color(0xFF94A3B8);

  // ---------------------------------------------------------------------------
  // Semantic status (text-safe, WCAG AA on white and on their containers)
  // ---------------------------------------------------------------------------

  static const Color statusSuccess = Color(0xFF1B7A48);
  static const Color statusSuccessContainer = Color(0xFFE1F3E8);
  static const Color onStatusSuccessContainer = Color(0xFF14532D);

  static const Color statusWarning = Color(0xFFA35200);
  static const Color statusWarningContainer = Color(0xFFFDF0D6);
  static const Color onStatusWarningContainer = Color(0xFF7A3D00);

  static const Color statusInfo = Color(0xFF1F5FA8);
  static const Color statusInfoContainer = Color(0xFFE2EDF9);
  static const Color onStatusInfoContainer = Color(0xFF1A3F70);

  static const Color statusError = Color(0xFFC62828);
  static const Color statusErrorContainer = Color(0xFFFCE4E4);
  static const Color onStatusErrorContainer = Color(0xFF7F1D1D);

  // ---------------------------------------------------------------------------
  // Extra category accents (see `AppAccent`); icon fills only, not text
  // ---------------------------------------------------------------------------

  static const Color accentRed = Color(0xFFD9283B);
  static const Color accentRedSoft = Color(0xFFFCE8EA);
  static const Color accentAmber = Color(0xFFC46A00);
  static const Color accentPurple = Color(0xFF6B3FA0);
  static const Color accentPurpleSoft = Color(0xFFF0E8FA);
}
