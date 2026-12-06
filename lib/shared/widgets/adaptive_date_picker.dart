import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:e_presensimobile/shared/widgets/adaptive_dialog.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Text-adjusted screen width below which the Material picker drops its
/// entry-mode toggle (measured: 320dp at 3.0× overflows, 360dp fits).
const double _minWidthForEntryToggle = 120;

/// Native date picker: the Material date picker dialog on Android, a
/// `CupertinoDatePicker` wheel in a bottom popup on iOS.
///
/// Returns the chosen date without a time component, or `null` when the user
/// cancels. [initialDate] is clamped into [firstDate]..[lastDate].
Future<DateTime?> pickDate(
  BuildContext context, {
  required DateTime firstDate,
  required DateTime lastDate,
  DateTime? initialDate,
  String? helpText,
}) async {
  final first = DateUtils.dateOnly(firstDate);
  final last = DateUtils.dateOnly(lastDate);
  var initial = DateUtils.dateOnly(initialDate ?? first);
  if (initial.isBefore(first)) initial = first;
  if (initial.isAfter(last)) initial = last;

  if (!isCupertinoPlatform(context)) {
    // Flutter's Material picker header overflows when it also carries the
    // calendar/keyboard toggle on very narrow screens at the largest text
    // sizes (e.g. 320dp at 3.0×). There, show the calendar without the
    // toggle; everywhere else keep both entry modes.
    final textAdjustedWidth =
        MediaQuery.sizeOf(context).width /
        MediaQuery.textScalerOf(context).scale(1);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
      helpText: helpText,
      initialEntryMode: textAdjustedWidth < _minWidthForEntryToggle
          ? DatePickerEntryMode.calendarOnly
          : DatePickerEntryMode.calendar,
    );
    return picked == null ? null : DateUtils.dateOnly(picked);
  }

  return showCupertinoModalPopup<DateTime>(
    context: context,
    builder: (_) => _CupertinoDateSheet(
      initial: initial,
      first: first,
      last: last,
      title: helpText,
    ),
  );
}

class _CupertinoDateSheet extends StatefulWidget {
  final DateTime initial;
  final DateTime first;
  final DateTime last;
  final String? title;

  const _CupertinoDateSheet({
    required this.initial,
    required this.first,
    required this.last,
    this.title,
  });

  @override
  State<_CupertinoDateSheet> createState() => _CupertinoDateSheetState();
}

class _CupertinoDateSheetState extends State<_CupertinoDateSheet> {
  /// Standard iOS picker height.
  static const double _pickerHeight = 216;

  late DateTime _value = widget.initial;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: widget.title,
      child: Material(
        color: colorScheme.surface,
        borderRadius: AppRadius.sheet,
        clipBehavior: Clip.antiAlias,
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Cancel / Done only (no title), so the bar stays one row tall
              // at the largest text sizes; the title names the route instead.
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: CupertinoButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(
                        'Batal',
                        style: textTheme.labelLarge?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                  Flexible(
                    child: CupertinoButton(
                      onPressed: () => Navigator.of(context).pop(_value),
                      child: Text(
                        'Selesai',
                        style: textTheme.labelLarge?.copyWith(
                          color: colorScheme.primary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const Divider(height: 1),
              SizedBox(
                height: _pickerHeight,
                child: CupertinoDatePicker(
                  mode: CupertinoDatePickerMode.date,
                  dateOrder: DatePickerDateOrder.dmy,
                  initialDateTime: widget.initial,
                  minimumDate: widget.first,
                  maximumDate: widget.last,
                  onDateTimeChanged: (value) =>
                      _value = DateUtils.dateOnly(value),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
