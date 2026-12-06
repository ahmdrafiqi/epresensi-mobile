import 'dart:async';

import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/employee_time_format.dart';
import 'package:flutter/material.dart';

/// "Presensi hari ini" card: today's date, the device clock, the attendance
/// status and the screen's single primary action.
///
/// The backend has no attendance-status endpoint yet, so status and the
/// check-in/out slots are shown as "not available" instead of invented values.
class TodayAttendanceCard extends StatefulWidget {
  final VoidCallback onOpenAttendance;

  /// Clock source; injectable for tests.
  final DateTime Function() now;

  const TodayAttendanceCard({
    super.key,
    required this.onOpenAttendance,
    this.now = DateTime.now,
  });

  @override
  State<TodayAttendanceCard> createState() => _TodayAttendanceCardState();
}

class _TodayAttendanceCardState extends State<TodayAttendanceCard> {
  Timer? _timer;
  late DateTime _now;

  @override
  void initState() {
    super.initState();
    _now = widget.now();
    _scheduleNextMinute();
  }

  void _scheduleNextMinute() {
    final secondsLeft = 60 - _now.second;
    _timer = Timer(Duration(seconds: secondsLeft), () {
      if (!mounted) return;
      setState(() => _now = widget.now());
      _scheduleNextMinute();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final colorScheme = theme.colorScheme;
    const tabular = [FontFeature.tabularFigures()];

    return Card(
      child: Padding(
        padding: AppSpacing.card,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      'Presensi hari ini',
                      style: textTheme.titleSmall?.copyWith(
                        color: colorScheme.secondary,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    EmployeeTimeFormat.longDate(_now),
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    EmployeeTimeFormat.clock(_now),
                    semanticsLabel: 'Pukul ${EmployeeTimeFormat.clock(_now)}',
                    style: textTheme.headlineLarge?.copyWith(
                      color: colorScheme.secondary,
                      fontFeatures: tabular,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const _StatusPill(label: 'Status presensi belum tersedia'),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            const _CheckTimesRow(),
            const SizedBox(height: AppSpacing.lg),
            // Minimum (not fixed) height: the label wraps at large text sizes.
            ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSizes.buttonHeightLarge,
              ),
              child: FilledButton.icon(
                onPressed: widget.onOpenAttendance,
                iconAlignment: IconAlignment.end,
                icon: const Icon(Icons.arrow_forward_rounded),
                label: const Text('Buka Presensi', textAlign: TextAlign.center),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Neutral status pill: icon + text, never color alone.
class _StatusPill extends StatelessWidget {
  final String label;

  const _StatusPill({required this.label});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainer,
        borderRadius: AppRadius.chip,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: AppSizes.iconSm,
            color: colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              label,
              style: textTheme.labelMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CheckTimesRow extends StatelessWidget {
  const _CheckTimesRow();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        borderRadius: AppRadius.control,
      ),
      child: const IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: _CheckTimeSlot(label: 'Masuk', icon: Icons.login_rounded),
            ),
            VerticalDivider(width: 1, thickness: 1),
            Expanded(
              child: _CheckTimeSlot(
                label: 'Pulang',
                icon: Icons.logout_rounded,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CheckTimeSlot extends StatelessWidget {
  final String label;
  final IconData icon;

  const _CheckTimeSlot({required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Semantics(
      container: true,
      label: 'Jam ${label.toLowerCase()} belum tersedia',
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    icon,
                    size: AppSizes.iconSm,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    child: Text(
                      label,
                      style: textTheme.labelMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                '--:--',
                style: textTheme.titleMedium?.copyWith(
                  color: colorScheme.secondary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
