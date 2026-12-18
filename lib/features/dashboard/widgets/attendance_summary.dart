import 'package:e_presensimobile/app/theme/app_accent.dart';
import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:e_presensimobile/features/dashboard/widgets/dashboard_section_state.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/dashboard_section_header.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/employee_layout.dart';
import 'package:flutter/material.dart';

/// Employee attendance summary ("Ringkasan Kehadiran").
///
/// No summary endpoint exists yet, so values render as "—" (announced as
/// "belum tersedia") with an explanatory note. Pass [status] when data loading
/// is wired up: loading shows placeholders, error shows a retry action.
class AttendanceSummary extends StatelessWidget {
  final DashboardSectionStatus status;
  final VoidCallback? onRetry;

  const AttendanceSummary({
    super.key,
    this.status = DashboardSectionStatus.empty,
    this.onRetry,
  });

  static const List<({IconData icon, String label, AppAccent accent})>
  _metrics = [
    (
      icon: Icons.percent_rounded,
      label: 'Rasio kehadiran',
      accent: AppAccent.blue,
    ),
    (
      icon: Icons.event_available_outlined,
      label: 'Sisa cuti tahunan',
      accent: AppAccent.green,
    ),
    (icon: Icons.more_time_rounded, label: 'Lembur', accent: AppAccent.amber),
    (
      icon: Icons.history_rounded,
      label: 'Absensi terakhir',
      accent: AppAccent.purple,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final isLoading = status == DashboardSectionStatus.loading;
    final isError = status == DashboardSectionStatus.error;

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
            for (final metric in _metrics)
              _MetricTile(
                icon: metric.icon,
                label: metric.label,
                accent: metric.accent,
                isLoading: isLoading,
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              isError
                  ? Icons.error_outline_rounded
                  : Icons.info_outline_rounded,
              size: AppSizes.iconSm,
              color: isError ? colorScheme.error : colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                switch (status) {
                  DashboardSectionStatus.loading => 'Memuat ringkasan…',
                  DashboardSectionStatus.empty =>
                    'Data ringkasan belum tersedia.',
                  DashboardSectionStatus.error =>
                    'Ringkasan gagal dimuat. Periksa koneksi, lalu coba lagi.',
                },
                style: textTheme.bodySmall?.copyWith(
                  color: isError
                      ? colorScheme.error
                      : colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
        if (isError && onRetry != null)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Coba lagi'),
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
  final bool isLoading;

  const _MetricTile({
    required this.icon,
    required this.label,
    required this.accent,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Semantics(
      container: true,
      label: isLoading ? '$label, memuat' : '$label, belum tersedia',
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
                    '—',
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
