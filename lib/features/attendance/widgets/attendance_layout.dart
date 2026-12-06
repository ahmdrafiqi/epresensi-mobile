import 'dart:math' as math;

import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:flutter/widgets.dart';

/// Layout metrics for the Presensi screen, derived from [MediaQuery] so
/// widgets can pick row/column arrangements during build.
class AttendanceLayout {
  /// Max content width on tablets / landscape (MASTER §4).
  static const double maxContentWidth = 640;

  static double gutter(BuildContext context) {
    return MediaQuery.sizeOf(context).width >= 600
        ? AppSpacing.screenHorizontalWide
        : AppSpacing.screenHorizontal;
  }

  /// Width inside a card, in unscaled-text units: shrinks as the user's text
  /// size grows, so side-by-side layouts stack before they overflow.
  static double textAdjustedCardWidth(BuildContext context) {
    final screen = MediaQuery.sizeOf(context).width;
    final inner =
        math.min(screen, maxContentWidth) -
        gutter(context) * 2 -
        AppSpacing.cardPadding * 2;
    return inner / MediaQuery.textScalerOf(context).scale(1);
  }
}
