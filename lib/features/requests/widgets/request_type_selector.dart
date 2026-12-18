import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/employee_layout.dart';
import 'package:e_presensimobile/shared/widgets/adaptive_dialog.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Choice between a few request types, with no default selection.
///
/// Native segmented control per platform (Material `SegmentedButton`,
/// `CupertinoSlidingSegmentedControl` on iOS). When the user's text size
/// leaves too little room, it becomes a vertical list of options so labels
/// never truncate. Same pattern as the Riwayat period selector.
class RequestTypeSelector extends StatelessWidget {
  /// Below this text-adjusted width, the segments no longer fit.
  static const double _minSegmentedWidth = 210;

  /// Name read by screen readers.
  final String label;
  final bool isRequired;
  final List<String> types;
  final String? selected;
  final ValueChanged<String> onChanged;
  final FocusNode? focusNode;

  /// Marks the control as invalid (the message itself is shown by the page).
  final String? errorText;

  const RequestTypeSelector({
    super.key,
    this.label = 'Jenis pengajuan',
    this.isRequired = true,
    required this.types,
    required this.selected,
    required this.onChanged,
    this.focusNode,
    this.errorText,
  });

  @override
  Widget build(BuildContext context) {
    final Widget control;
    if (EmployeeLayout.textAdjustedWidth(context) < _minSegmentedWidth) {
      control = _VerticalOptions(
        types: types,
        selected: selected,
        onChanged: onChanged,
        hasError: errorText != null,
      );
    } else if (isCupertinoPlatform(context)) {
      control = _CupertinoSegments(
        types: types,
        selected: selected,
        onChanged: onChanged,
      );
    } else {
      final colorScheme = Theme.of(context).colorScheme;
      control = SegmentedButton<String>(
        expandedInsets: EdgeInsets.zero,
        showSelectedIcon: false,
        emptySelectionAllowed: true,
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(
            Size(0, AppSizes.minTouchTarget),
          ),
          side: errorText == null
              ? null
              : WidgetStatePropertyAll(BorderSide(color: colorScheme.error)),
        ),
        segments: [
          for (final type in types)
            ButtonSegment(value: type, label: Text(type)),
        ],
        selected: {?selected},
        onSelectionChanged: (selection) {
          // Tapping the selected segment would clear it; keep the choice.
          if (selection.isNotEmpty) onChanged(selection.first);
        },
      );
    }

    return Focus(
      focusNode: focusNode,
      skipTraversal: true,
      child: Semantics(
        container: true,
        label: isRequired ? '$label, wajib diisi' : label,
        explicitChildNodes: true,
        child: control,
      ),
    );
  }
}

class _CupertinoSegments extends StatelessWidget {
  final List<String> types;
  final String? selected;
  final ValueChanged<String> onChanged;

  const _CupertinoSegments({
    required this.types,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return SizedBox(
      width: double.infinity,
      child: CupertinoSlidingSegmentedControl<String>(
        backgroundColor: colorScheme.secondaryContainer,
        groupValue: selected,
        onValueChanged: (value) {
          if (value != null) onChanged(value);
        },
        children: {
          for (final type in types)
            type: Semantics(
              button: true,
              inMutuallyExclusiveGroup: true,
              selected: type == selected,
              child: Padding(
                // Taller than the iOS default so the target reaches 48dp.
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                child: Text(
                  type,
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
  final List<String> types;
  final String? selected;
  final ValueChanged<String> onChanged;
  final bool hasError;

  const _VerticalOptions({
    required this.types,
    required this.selected,
    required this.onChanged,
    required this.hasError,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      semanticContainer: false,
      clipBehavior: Clip.antiAlias,
      shape: hasError
          ? RoundedRectangleBorder(
              borderRadius: AppRadius.cardRadius,
              side: BorderSide(color: colorScheme.error),
            )
          : null,
      child: Column(
        children: [
          for (var index = 0; index < types.length; index++) ...[
            if (index > 0) const Divider(height: 1),
            Semantics(
              inMutuallyExclusiveGroup: true,
              child: ListTile(
                selected: types[index] == selected,
                selectedColor: colorScheme.secondary,
                selectedTileColor: colorScheme.secondaryContainer,
                title: Text(types[index]),
                trailing: types[index] == selected
                    ? const Icon(Icons.check_rounded)
                    : null,
                onTap: () => onChanged(types[index]),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
