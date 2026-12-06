import 'dart:async';

import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:e_presensimobile/app/theme/app_status_colors.dart';
import 'package:e_presensimobile/features/attendance/models/attendance_capture.dart';
import 'package:e_presensimobile/features/attendance/widgets/attendance_evidence_preview.dart';
import 'package:e_presensimobile/features/attendance/widgets/attendance_layout.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/employee_time_format.dart';
import 'package:flutter/material.dart';

enum AttendanceDayStatus { notCheckedIn, checkedIn, checkedOut }

/// "Presensi hari ini": date, live device clock, today's status, check-in/out
/// times, the screen's single primary action and the local-only notice.
class AttendanceTodayCard extends StatefulWidget {
  final AttendanceDayStatus status;
  final DateTime? checkInTime;
  final DateTime? checkOutTime;

  /// Evidence waiting for confirmation; shown as a thumbnail above the button.
  final AttendanceEvidence? pendingEvidence;

  final String primaryLabel;

  /// Null disables the primary button.
  final VoidCallback? onPrimary;

  /// Shows a progress indicator inside the (disabled) primary button.
  final bool isBusy;

  /// Retake action while evidence waits for confirmation.
  final VoidCallback? onRetake;

  /// Clock source; injectable for tests.
  final DateTime Function() now;

  const AttendanceTodayCard({
    super.key,
    required this.status,
    required this.primaryLabel,
    this.checkInTime,
    this.checkOutTime,
    this.pendingEvidence,
    this.onPrimary,
    this.isBusy = false,
    this.onRetake,
    this.now = DateTime.now,
  });

  @override
  State<AttendanceTodayCard> createState() => _AttendanceTodayCardState();
}

class _AttendanceTodayCardState extends State<AttendanceTodayCard> {
  Timer? _timer;
  late DateTime _now;

  @override
  void initState() {
    super.initState();
    _now = widget.now();
    _scheduleNextMinute();
  }

  void _scheduleNextMinute() {
    _timer = Timer(Duration(seconds: 60 - _now.second), () {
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
    final clock = EmployeeTimeFormat.clock(_now);
    final evidence = widget.pendingEvidence;

    // Not a semantics container, so loose text is not hoisted ahead of the
    // card's header in screen-reader order.
    return Card(
      semanticContainer: false,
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
                    clock,
                    semanticsLabel: 'Pukul $clock waktu perangkat',
                    style: textTheme.headlineLarge?.copyWith(
                      color: colorScheme.secondary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: _DayStatusPill(status: widget.status),
            ),
            const SizedBox(height: AppSpacing.lg),
            _CheckTimes(
              checkIn: widget.checkInTime,
              checkOut: widget.checkOutTime,
            ),
            const SizedBox(height: AppSpacing.lg),
            if (evidence != null) ...[
              _EvidenceSummary(evidence: evidence),
              const SizedBox(height: AppSpacing.md),
            ],
            _PrimaryButton(
              label: widget.primaryLabel,
              onPressed: widget.onPrimary,
              isBusy: widget.isBusy,
            ),
            if (widget.onRetake != null) ...[
              const SizedBox(height: AppSpacing.sm),
              TextButton(
                onPressed: widget.onRetake,
                child: const Text(
                  'Ambil ulang foto dan lokasi',
                  textAlign: TextAlign.center,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            const _LocalOnlyNotice(),
          ],
        ),
      ),
    );
  }
}

/// Today's status: container color + icon + text (never color alone).
class _DayStatusPill extends StatelessWidget {
  final AttendanceDayStatus status;

  const _DayStatusPill({required this.status});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = AppStatusColors.of(context);

    final (label, icon, background, foreground) = switch (status) {
      AttendanceDayStatus.notCheckedIn => (
        'Belum absen masuk',
        Icons.schedule_rounded,
        colorScheme.surfaceContainer,
        colorScheme.onSurfaceVariant,
      ),
      AttendanceDayStatus.checkedIn => (
        'Absen masuk belum terkirim',
        Icons.cloud_off_rounded,
        colors.warningContainer,
        colors.onWarningContainer,
      ),
      AttendanceDayStatus.checkedOut => (
        'Presensi tersimpan di perangkat',
        Icons.cloud_off_rounded,
        colors.infoContainer,
        colors.onInfoContainer,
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
class _CheckTimes extends StatelessWidget {
  final DateTime? checkIn;
  final DateTime? checkOut;

  const _CheckTimes({required this.checkIn, required this.checkOut});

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
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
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

/// Thumbnail + metadata next to the confirm button, so the decision is made
/// with the evidence in view.
class _EvidenceSummary extends StatelessWidget {
  final AttendanceEvidence evidence;

  const _EvidenceSummary({required this.evidence});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final accuracy = evidence.location.accuracyMeters.toStringAsFixed(0);

    return Row(
      children: [
        ClipRRect(
          borderRadius: AppRadius.control,
          child: SizedBox.square(
            dimension: AppSizes.avatarLg,
            child: AttendancePhoto(path: evidence.photoPath),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Foto ${EmployeeTimeFormat.clock(evidence.photoTakenAt)}',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  'Lokasi ±$accuracy m',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Large primary button with a minimum (not fixed) height, so the label can
/// wrap at large text sizes instead of being clipped.
class _PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isBusy;

  const _PrimaryButton({
    required this.label,
    required this.onPressed,
    required this.isBusy,
  });

  @override
  Widget build(BuildContext context) {
    final text = Text(label, textAlign: TextAlign.center);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSizes.buttonHeightLarge),
      child: FilledButton(
        onPressed: onPressed,
        child: isBusy
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox.square(
                    dimension: AppSizes.iconMd,
                    child: CircularProgressIndicator.adaptive(strokeWidth: 2),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Flexible(child: text),
                ],
              )
            : text,
      ),
    );
  }
}

class _LocalOnlyNotice extends StatelessWidget {
  const _LocalOnlyNotice();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurfaceVariant;
    return Semantics(
      container: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: Icon(
              Icons.info_outline_rounded,
              size: AppSizes.iconSm,
              color: color,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'Waktu dan lokasi berasal dari perangkat. Data presensi hanya '
              'tersimpan di perangkat ini dan belum dikirim ke server.',
              style: theme.textTheme.bodySmall?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
