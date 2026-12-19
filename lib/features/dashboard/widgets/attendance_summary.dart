import 'package:e_presensimobile/app/theme/app_accent.dart';
import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:e_presensimobile/features/auth/presentation/sign_in_again.dart';
import 'package:e_presensimobile/features/dashboard/data/dashboard_summary_service.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/dashboard_section_header.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/employee_layout.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/employee_time_format.dart';
import 'package:e_presensimobile/shared/data/api_client.dart';
import 'package:e_presensimobile/shared/formatting/indonesian_date.dart';
import 'package:e_presensimobile/shared/widgets/staggered_entrance_list.dart';
import 'package:flutter/material.dart';

/// Employee attendance summary ("Ringkasan Kehadiran").
///
/// Values the server does not know render as "—" (announced as "belum
/// tersedia") with a note. Lembur has no source at all yet.
class AttendanceSummary extends StatefulWidget {
  final DashboardSummaryService? service;

  const AttendanceSummary({super.key, this.service});

  @override
  State<AttendanceSummary> createState() => _AttendanceSummaryState();
}

class _AttendanceSummaryState extends State<AttendanceSummary> {
  late final DashboardSummaryService _service =
      widget.service ?? ApiDashboardSummaryService();

  /// Both null while loading.
  DashboardSummary? _summary;
  ApiException? _error;

  /// Latest request; older answers are ignored.
  int _request = 0;

  bool _isInitialized = false;
  int? _activationToken;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final token = StaggeredTabActivationScope.maybeOf(context);
    // Also when Beranda is opened again: there may be new attendance.
    if (!_isInitialized || token != _activationToken) _load();
    _isInitialized = true;
    _activationToken = token;
  }

  /// Loaded values stay visible while they are loaded again.
  Future<void> _load() async {
    final request = ++_request;
    setState(() => _error = null);
    DashboardSummary? summary;
    ApiException? error;
    try {
      summary = await _service.getSummary();
    } on ApiException catch (failure) {
      error = failure;
    }
    if (!mounted || request != _request) return;
    setState(() {
      _summary = summary;
      _error = error;
    });
  }

  /// "95,5%".
  static String? _ratio(num? value) =>
      value == null ? null : '${'$value'.replaceAll('.', ',')}%';

  /// "15 Des, 07:20".
  static String? _moment(DateTime? time) => time == null
      ? null
      : '${time.day} ${IndonesianDate.months[time.month - 1].substring(0, 3)}, '
            '${EmployeeTimeFormat.clock(time)}';

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final summary = _summary;
    final error = _error;
    final isLoading = summary == null && error == null;
    final signedOut = error?.kind == ApiErrorKind.signedOut;
    final leave = summary?.annualLeaveRemaining;

    final metrics = [
      (
        icon: Icons.percent_rounded,
        label: 'Rasio kehadiran',
        accent: AppAccent.blue,
        value: _ratio(summary?.attendanceRatio),
      ),
      (
        icon: Icons.event_available_outlined,
        label: 'Sisa cuti tahunan',
        accent: AppAccent.green,
        value: leave == null ? null : '$leave hari',
      ),
      (
        icon: Icons.more_time_rounded,
        label: 'Lembur',
        accent: AppAccent.amber,
        value: null,
      ),
      (
        icon: Icons.history_rounded,
        label: 'Absensi terakhir',
        accent: AppAccent.purple,
        value: _moment(summary?.lastAttendance),
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const DashboardSectionHeader(title: 'Ringkasan Kehadiran'),
        EqualColumns(
          // Two columns only when each tile keeps enough room at the current
          // text scale; otherwise stack them.
          columns: EmployeeLayout.textAdjustedWidth(context) >= 260 ? 2 : 1,
          spacing: AppSpacing.md,
          children: [
            for (final metric in metrics)
              _MetricTile(
                icon: metric.icon,
                label: metric.label,
                accent: metric.accent,
                value: metric.value,
                isLoading: isLoading,
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              error != null
                  ? Icons.error_outline_rounded
                  : Icons.info_outline_rounded,
              size: AppSizes.iconSm,
              color: error != null
                  ? colorScheme.error
                  : colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                error != null
                    ? 'Ringkasan gagal dimuat. ${error.message}'
                    : isLoading
                    ? 'Memuat ringkasan…'
                    : 'Tanda — berarti datanya belum tersedia.',
                style: textTheme.bodySmall?.copyWith(
                  color: error != null
                      ? colorScheme.error
                      : colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
        if (error != null)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: signedOut ? () => signInAgain(context) : _load,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(signedOut ? 'Login ulang' : 'Coba lagi'),
            ),
          ),
      ],
    );
  }
}

class _MetricTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final AppAccent accent;
  final String? value;
  final bool isLoading;

  const _MetricTile({
    required this.icon,
    required this.label,
    required this.accent,
    required this.value,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Semantics(
      container: true,
      label: isLoading
          ? '$label, memuat'
          : '$label, ${value ?? 'belum tersedia'}',
      child: ExcludeSemantics(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: AppSizes.iconContainer,
                  height: AppSizes.iconContainer,
                  decoration: BoxDecoration(
                    color: accent.soft,
                    borderRadius: AppRadius.control,
                  ),
                  child: Icon(icon, size: AppSizes.iconMd, color: accent.solid),
                ),
                const SizedBox(height: AppSpacing.md),
                if (isLoading)
                  Container(
                    width: AppSpacing.huge,
                    height: AppSpacing.lg,
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainer,
                      borderRadius: AppRadius.chip,
                    ),
                  )
                else
                  Text(
                    value ?? '—',
                    style: textTheme.titleLarge?.copyWith(
                      color: colorScheme.secondary,
                    ),
                  ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  label,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
