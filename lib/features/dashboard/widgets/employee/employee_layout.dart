import 'dart:math' as math;

import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:flutter/widgets.dart';

/// Layout metrics shared by the employee dashboard sections.
///
/// Derived from [MediaQuery] (not `LayoutBuilder`) so sections can choose
/// their column count during build.
class EmployeeLayout {
  /// Max content width on tablets / landscape.
  static const double maxContentWidth = 640;

  static double gutter(BuildContext context) {
    return MediaQuery.sizeOf(context).width >= 600
        ? AppSpacing.screenHorizontalWide
        : AppSpacing.screenHorizontal;
  }

  /// Width available to a section inside the screen gutters.
  static double contentWidth(BuildContext context) {
    final screen = MediaQuery.sizeOf(context).width;
    return math.min(screen, maxContentWidth) - gutter(context) * 2;
  }

  /// Content width expressed in "unscaled text" units, so column decisions
  /// follow the user's text size as well as the screen size.
  static double textAdjustedWidth(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return contentWidth(context) / scale;
  }
}

/// Lays [children] out in rows of [columns] equal-width cells.
class EqualColumns extends StatelessWidget {
  final int columns;
  final double spacing;
  final List<Widget> children;

  const EqualColumns({
    super.key,
    required this.columns,
    required this.spacing,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var start = 0; start < children.length; start += columns) {
      final cells = <Widget>[];
      for (var index = start; index < start + columns; index++) {
        if (index > start) cells.add(SizedBox(width: spacing));
        cells.add(
          Expanded(
            child: index < children.length
                ? children[index]
                : const SizedBox.shrink(),
          ),
        );
      }
      if (rows.isNotEmpty) rows.add(SizedBox(height: spacing));
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: cells,
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows,
    );
  }
}
