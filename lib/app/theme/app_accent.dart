import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Category colors for icons and metric tiles.
///
/// They only help to tell items apart: every use sits next to a text label.
/// An icon in [solid] sits on a [soft] container, ≥ 3:1.
enum AppAccent {
  red(AppColors.accentRed, AppColors.accentRedSoft),
  ink(AppColors.ink, AppColors.inkSoft),
  blue(AppColors.primary, AppColors.primarySoft),
  green(AppColors.statusSuccess, AppColors.statusSuccessContainer),
  amber(AppColors.accentAmber, AppColors.statusWarningContainer),
  purple(AppColors.accentPurple, AppColors.accentPurpleSoft);

  const AppAccent(this.solid, this.soft);

  final Color solid;
  final Color soft;
}
