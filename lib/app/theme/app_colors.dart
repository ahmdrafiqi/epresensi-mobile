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

  /// Pertamina red. Primary brand color, primary actions, active states.
  static const Color primaryRed = Color(0xFFA81A1A);

  /// Pressed/hover variant of [primaryRed].
  static const Color primaryRedDark = Color(0xFF8A1414);

  /// Tinted surface for selected states and brand highlights.
  static const Color primaryRedSoft = Color(0xFFFDECEC);

  /// Text/icons placed on [primaryRedSoft].
  static const Color onPrimaryRedSoft = Color(0xFF6B1010);

  /// Corporate navy. Headings, primary text accents, secondary actions.
  static const Color primaryNavy = Color(0xFF1E293B);

  /// Tinted surface for navy-toned containers.
  static const Color primaryNavySoft = Color(0xFFE8EDF4);

  // ---------------------------------------------------------------------------
  // Neutrals
  // ---------------------------------------------------------------------------

  static const Color background = Color(0xFFF8FAFC);
  static const Color card = Color(0xFFFFFFFF);

  /// Subtle filled surfaces (chips, muted rows, skeletons).
  static const Color surfaceMuted = Color(0xFFF1F5F9);

  /// Body text. 17.8:1 on white.
  static const Color textPrimary = Color(0xFF0F172A);

  /// Secondary/supporting text. 7.6:1 on white, 7.2:1 on [background].
  static const Color textMuted = Color(0xFF475569);

  /// Legacy secondary text (4.8:1 on white). Prefer [textMuted] for
  /// small text in new UI.
  static const Color textSecondary = Color(0xFF64748B);

  /// Interactive boundaries (input borders, outlined buttons). 4.8:1 on white.
  static const Color outline = Color(0xFF64748B);

  /// Dividers and card borders (decorative, non-interactive).
  static const Color border = Color(0xFFE2E8F0);

  static const Color shadow = Color(0x14000000);
  static const Color scrim = Color(0x66000000);
  static const Color transparent = Color(0x00000000);
  static const Color black = Color(0xFF000000);
  static const Color whitePrimary = card;
  static const Color whiteDisabled = Color(0xFF94A3B8);

  // ---------------------------------------------------------------------------
  // Semantic status (text-safe, WCAG AA on white and on their containers)
  // ---------------------------------------------------------------------------

  static const Color statusSuccess = Color(0xFF15803D);
  static const Color statusSuccessContainer = Color(0xFFDCFCE7);
  static const Color onStatusSuccessContainer = Color(0xFF166534);

  static const Color statusWarning = Color(0xFFB45309);
  static const Color statusWarningContainer = Color(0xFFFEF3C7);
  static const Color onStatusWarningContainer = Color(0xFF92400E);

  static const Color statusInfo = Color(0xFF1D4ED8);
  static const Color statusInfoContainer = Color(0xFFDBEAFE);
  static const Color onStatusInfoContainer = Color(0xFF1E3A8A);

  static const Color statusError = Color(0xFFDC2626);
  static const Color statusErrorContainer = Color(0xFFFEE2E2);
  static const Color onStatusErrorContainer = Color(0xFF7F1D1D);

  // ---------------------------------------------------------------------------
  // Legacy accents — used by current screens. Kept unchanged until each
  // screen is redesigned; they are decorative (icon/fill) tints and do not
  // meet 4.5:1 as text. Migrate text usages to the `status*` tokens above.
  // ---------------------------------------------------------------------------

  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color info = Color(0xFF3B82F6);

  static const Color attendanceOrange = Color(0xFFF97316);
  static const Color attendanceOrangeSoft = Color(0xFFFFEDD5);
  static const Color leaveGreen = Color(0xFF16A34A);
  static const Color leaveGreenSoft = Color(0xFFDCFCE7);
  static const Color overtimeBlue = Color(0xFF2563EB);
  static const Color overtimeBlueSoft = Color(0xFFDBEAFE);
  static const Color historyRedSoft = Color(0xFFFEE2E2);
}
