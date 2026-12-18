import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:e_presensimobile/app/theme/app_status_colors.dart';
import 'package:e_presensimobile/features/history/models/attendance_history.dart';
import 'package:e_presensimobile/shared/formatting/indonesian_date.dart';
import 'package:e_presensimobile/shared/widgets/status_pill.dart';
import 'package:flutter/material.dart';

/// One day in "Daftar presensi": date, status and times. Not tappable: the
/// server has no further details.
class HistoryDayCard extends StatelessWidget {
  final HistoryDay day;

  const HistoryDayCard({super.key, required this.day});

  static String _time(DateTime? time) {
    if (time == null) return '—';
    String two(int value) => value.toString().padLeft(2, '0');
    return '${two(time.hour)}.${two(time.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final date = IndonesianDate.dateWithWeekday(day.date);
    final hasTimes = day.checkIn != null || day.checkOut != null;
    final spokenTimes = [
      if (hasTimes) ...[
        day.checkIn == null
            ? 'jam masuk tidak ada'
            : 'masuk ${_time(day.checkIn)}',
        day.checkOut == null
            ? 'belum absen pulang'
            : 'pulang ${_time(day.checkOut)}',
      ],
    ];

    return Semantics(
      container: true,
      label: [date, day.label, ...spokenTimes].join(', '),
      child: ExcludeSemantics(
        child: Card(
          child: Padding(
            padding: AppSpacing.card,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Full width, so every card has the same size.
                const SizedBox(width: double.infinity),
                Text(
                  date,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.secondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                _buildPill(context),
                if (hasTimes) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Masuk ${_time(day.checkIn)} · '
                    'Pulang ${_time(day.checkOut)}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPill(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = AppStatusColors.of(context);
    final (icon, background, foreground) = switch (day.status) {
      HistoryStatus.onTime => (
        Icons.check_circle_outline_rounded,
        colors.successContainer,
        colors.onSuccessContainer,
      ),
      HistoryStatus.late => (
        Icons.schedule_rounded,
        colors.warningContainer,
        colors.onWarningContainer,
      ),
      HistoryStatus.permit || HistoryStatus.leave => (
        Icons.event_available_outlined,
        colors.infoContainer,
        colors.onInfoContainer,
      ),
      HistoryStatus.absent => (
        Icons.cancel_outlined,
        scheme.errorContainer,
        scheme.onErrorContainer,
      ),
      HistoryStatus.other => (
        Icons.info_outline_rounded,
        scheme.surfaceContainer,
        scheme.onSurfaceVariant,
      ),
    };
    return StatusPill(
      icon: icon,
      label: day.label,
      background: background,
      foreground: foreground,
    );
  }
}
