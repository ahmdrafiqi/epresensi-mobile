import 'package:flutter/widgets.dart';

/// 4dp-based spacing scale. Use these instead of raw numbers in
/// `EdgeInsets`, `SizedBox` gaps and `Column/Row` spacing.
class AppSpacing {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;
  static const double huge = 40;
  static const double massive = 48;

  /// Horizontal gutter for screen content on phones.
  static const double screenHorizontal = lg;

  /// Horizontal gutter on wide layouts (tablets, landscape ≥ 600dp).
  static const double screenHorizontalWide = xxl;

  /// Vertical gap between major sections of a screen.
  static const double section = xxl;

  /// Inner padding of a standard card.
  static const double cardPadding = lg;

  /// Gap between stacked cards / list items.
  static const double itemGap = md;

  /// Default screen padding.
  static const EdgeInsets screenPadding = EdgeInsets.symmetric(
    horizontal: screenHorizontal,
  );

  /// Default card padding.
  static const EdgeInsets card = EdgeInsets.all(cardPadding);
}

/// Corner radius scale.
class AppRadius {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double pill = 999;

  /// Buttons and inputs.
  static const BorderRadius control = BorderRadius.all(Radius.circular(md));

  /// Cards and list containers.
  static const BorderRadius cardRadius = BorderRadius.all(Radius.circular(lg));

  /// Chips, badges and status pills.
  static const BorderRadius chip = BorderRadius.all(Radius.circular(sm));

  /// Dialogs.
  static const BorderRadius dialog = BorderRadius.all(Radius.circular(xl));

  /// Bottom sheets (top corners only).
  static const BorderRadius sheet = BorderRadius.vertical(
    top: Radius.circular(xl),
  );
}

/// Component sizes.
class AppSizes {
  /// Minimum touch target (Material 48dp; satisfies iOS 44pt).
  static const double minTouchTarget = 48;

  /// Primary/secondary button height.
  static const double buttonHeight = 48;

  /// Prominent single-CTA button height (e.g. "Absen Masuk").
  static const double buttonHeightLarge = 52;

  /// Text field height (single line).
  static const double inputHeight = 52;

  /// Bottom navigation bar height (excluding safe area).
  static const double bottomNavHeight = 72;

  /// Standard list tile minimum height.
  static const double listTileMinHeight = 56;

  static const double iconSm = 16;
  static const double iconMd = 20;
  static const double iconLg = 24;
  static const double iconXl = 32;

  /// Leading icon container in list rows / cards.
  static const double iconContainer = 40;

  static const double avatarSm = 32;
  static const double avatarMd = 40;
  static const double avatarLg = 64;

  static const double borderWidth = 1;
  static const double focusBorderWidth = 2;
}

/// Motion tokens. Respect `MediaQuery.disableAnimationsOf(context)`.
class AppDurations {
  /// Press feedback, small state changes.
  static const Duration fast = Duration(milliseconds: 150);

  /// Expand/collapse, crossfades.
  static const Duration medium = Duration(milliseconds: 250);

  /// Page and sheet transitions.
  static const Duration slow = Duration(milliseconds: 350);

  /// Stagger offset between list items on entrance.
  static const Duration stagger = Duration(milliseconds: 40);
}
