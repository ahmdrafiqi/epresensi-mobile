import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:e_presensimobile/features/dashboard/widgets/dashboard_section_state.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/dashboard_section_header.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/employee_layout.dart';
import 'package:flutter/material.dart';

/// "Ringkasan": six text-only tiles for the selected period.
///
/// No history endpoint exists yet, so every value is "—" (announced as
/// "belum tersedia"). [status] switches to placeholders (loading) or a retry
/// message (error) once data loading is wired up; nothing is simulated.
class HistorySummarySection extends StatelessWidget {
  static const metrics = [
    'Hadir',
    'Tepat Waktu',
    'Terlambat',
    'Izin',
    'Cuti',
    'Tanpa Keterangan',
  ];

  final DashboardSectionStatus status;
  final VoidCallback? onRetry;

  const HistorySummarySection({
    super.key,
    this.status = DashboardSectionStatus.empty,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final isLoading = status == DashboardSectionStatus.loading;
    final isError = status == DashboardSectionStatus.error;
    final color = isError ? colorScheme.error : colorScheme.onSurfaceVariant;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const DashboardSectionHeader(title: 'Ringkasan'),
        EqualColumns(
          columns: EmployeeLayout.textAdjustedWidth(context) >= 260 ? 2 : 1,
          spacing: AppSpacing.md,
          children: [
            for (final label in metrics)
              _MetricTile(label: label, isLoading: isLoading),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Semantics(
          container: true,
          liveRegion: true,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(
                child: Icon(
                  isError
                      ? Icons.error_outline_rounded
                      : Icons.info_outline_rounded,
                  size: AppSizes.iconSm,
                  color: color,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(switch (status) {
                  DashboardSectionStatus.loading => 'Memuat ringkasan…',
                  DashboardSectionStatus.empty =>
                    'Data riwayat belum tersedia.',
                  DashboardSectionStatus.error =>
                    'Ringkasan gagal dimuat. Periksa koneksi, lalu coba lagi.',
                }, style: textTheme.bodySmall?.copyWith(color: color)),
              ),
            ],
          ),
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
  final String label;
  final bool isLoading;

  const _MetricTile({required this.label, required this.isLoading});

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
                Text(
                  label,
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                if (isLoading)
                  // Skeleton sized like the value line (no layout jump).
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.xxs,
                    ),
                    child: Container(
                      width: AppSpacing.huge,
                      height: AppSpacing.lg,
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainer,
                        borderRadius: AppRadius.chip,
                      ),
                    ),
                  )
                else
                  Text(
                    '—',
                    style: textTheme.titleMedium?.copyWith(
                      color: colorScheme.secondary,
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
