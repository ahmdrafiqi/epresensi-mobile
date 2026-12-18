import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/employee_layout.dart';
import 'package:e_presensimobile/features/history/models/history_period.dart';
import 'package:e_presensimobile/shared/widgets/adaptive_dialog.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Week / month / year switch.
///
/// Native segmented control per platform (Material `SegmentedButton`,
/// `CupertinoSlidingSegmentedControl` on iOS). When the user's text size
/// leaves too little room for three segments, it becomes a vertical list of
/// full-width options so labels never truncate or overflow.
class HistoryPeriodSelector extends StatelessWidget {
  /// Below this text-adjusted width, three segments no longer fit.
  static const double _minSegmentedWidth = 210;

  final HistoryPeriod selected;
  final ValueChanged<HistoryPeriod> onChanged;

  const HistoryPeriodSelector({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    if (EmployeeLayout.textAdjustedWidth(context) < _minSegmentedWidth) {
      return _VerticalOptions(selected: selected, onChanged: onChanged);
    }
    if (isCupertinoPlatform(context)) {
      return _CupertinoSegments(selected: selected, onChanged: onChanged);
    }
    return SegmentedButton<HistoryPeriod>(
      expandedInsets: EdgeInsets.zero,
      showSelectedIcon: false,
      style: const ButtonStyle(
        minimumSize: WidgetStatePropertyAll(Size(0, AppSizes.minTouchTarget)),
      ),
      segments: [
        for (final period in HistoryPeriod.values)
          ButtonSegment(value: period, label: Text(period.label)),
      ],
      selected: {selected},
      onSelectionChanged: (selection) => onChanged(selection.first),
    );
  }
}

class _CupertinoSegments extends StatelessWidget {
  final HistoryPeriod selected;
  final ValueChanged<HistoryPeriod> onChanged;

  const _CupertinoSegments({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return SizedBox(
      width: double.infinity,
      child: CupertinoSlidingSegmentedControl<HistoryPeriod>(
        backgroundColor: colorScheme.secondaryContainer,
        groupValue: selected,
        onValueChanged: (value) {
          if (value != null) onChanged(value);
        },
        children: {
          for (final period in HistoryPeriod.values)
            period: Semantics(
              button: true,
              inMutuallyExclusiveGroup: true,
              selected: period == selected,
              child: Padding(
                // Taller than the iOS default so the target reaches 48dp.
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                child: Text(
                  period.label,
                  textAlign: TextAlign.center,
                  style: textTheme.labelLarge?.copyWith(
                    color: colorScheme.secondary,
                  ),
                ),
              ),
            ),
        },
      ),
    );
  }
}

class _VerticalOptions extends StatelessWidget {
  final HistoryPeriod selected;
  final ValueChanged<HistoryPeriod> onChanged;

  const _VerticalOptions({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    const options = HistoryPeriod.values;

    return Card(
      semanticContainer: false,
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var index = 0; index < options.length; index++) ...[
            if (index > 0) const Divider(height: 1),
            Semantics(
              inMutuallyExclusiveGroup: true,
              child: ListTile(
                selected: options[index] == selected,
                selectedColor: colorScheme.secondary,
                selectedTileColor: colorScheme.secondaryContainer,
                title: Text(options[index].label),
                trailing: options[index] == selected
                    ? const Icon(Icons.check_rounded)
                    : null,
                onTap: () => onChanged(options[index]),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
