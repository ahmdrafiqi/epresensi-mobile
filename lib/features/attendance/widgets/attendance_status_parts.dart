import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:e_presensimobile/app/theme/app_status_colors.dart';
import 'package:e_presensimobile/features/attendance/models/attendance_today.dart';
import 'package:e_presensimobile/features/attendance/widgets/attendance_layout.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/employee_time_format.dart';
import 'package:flutter/material.dart';

/// Today's status, shown on the home screens and the Presensi page.
enum AttendanceDayStatus {
  loading,

  /// The server status could not be loaded.
  unavailable,
  notCheckedIn,
  checkedIn,
  checkedOut;

  static AttendanceDayStatus of(AttendanceToday today) {
    if (today.checkIn == null) return notCheckedIn;
    return today.checkOut == null ? checkedIn : checkedOut;
  }
}

/// Today's status: container color + icon + text (never color alone).
class AttendanceStatusPill extends StatelessWidget {
  final AttendanceDayStatus status;

  const AttendanceStatusPill({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = AppStatusColors.of(context);

    final (label, icon, background, foreground) = switch (status) {
      AttendanceDayStatus.loading => (
        'Memuat status presensi',
        Icons.sync_rounded,
        colorScheme.surfaceContainer,
        colorScheme.onSurfaceVariant,
      ),
      AttendanceDayStatus.unavailable => (
        'Status belum dapat dimuat',
        Icons.cloud_off_rounded,
        colors.warningContainer,
        colors.onWarningContainer,
      ),
      AttendanceDayStatus.notCheckedIn => (
        'Belum absen masuk',
        Icons.schedule_rounded,
        colorScheme.surfaceContainer,
        colorScheme.onSurfaceVariant,
      ),
      AttendanceDayStatus.checkedIn => (
        'Sudah absen masuk',
        Icons.login_rounded,
        colors.infoContainer,
        colors.onInfoContainer,
      ),
      AttendanceDayStatus.checkedOut => (
        'Sudah absen pulang',
        Icons.check_circle_outline_rounded,
        colors.successContainer,
        colors.onSuccessContainer,
      ),
    };

    return Semantics(
      container: true,
      liveRegion: true,
      label: 'Status: $label',
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            color: background,
            borderRadius: AppRadius.chip,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: AppSizes.iconSm, color: foreground),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: Text(
                  label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: foreground,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Masuk / Pulang times side by side; stacked when text is too large.
class AttendanceCheckTimes extends StatelessWidget {
  final DateTime? checkIn;
  final DateTime? checkOut;

  const AttendanceCheckTimes({
    super.key,
    required this.checkIn,
    required this.checkOut,
  });

  @override
  Widget build(BuildContext context) {
    final stacked = AttendanceLayout.textAdjustedCardWidth(context) < 180;
    const divider = Divider(height: 1, thickness: 1);
    const verticalDivider = VerticalDivider(width: 1, thickness: 1);
    final masuk = _CheckTimeSlot(
      label: 'Masuk',
      icon: Icons.login_rounded,
      time: checkIn,
    );
    final pulang = _CheckTimeSlot(
      label: 'Pulang',
      icon: Icons.logout_rounded,
      time: checkOut,
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: AppRadius.control,
      ),
      child: stacked
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [masuk, divider, pulang],
            )
          : IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: masuk),
                  verticalDivider,
                  Expanded(child: pulang),
                ],
              ),
            ),
    );
  }
}

class _CheckTimeSlot extends StatelessWidget {
  final String label;
  final IconData icon;
  final DateTime? time;

  const _CheckTimeSlot({
    required this.label,
    required this.icon,
    required this.time,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final value = time == null ? null : EmployeeTimeFormat.clock(time!);

    return Semantics(
      container: true,
      label: value == null
          ? 'Jam ${label.toLowerCase()} belum ada'
          : 'Jam ${label.toLowerCase()} $value',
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
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                value ?? '--:--',
                style: theme.textTheme.titleMedium?.copyWith(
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
