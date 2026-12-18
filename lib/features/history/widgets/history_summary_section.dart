import 'package:e_presensimobile/app/theme/app_accent.dart';
import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/dashboard_section_header.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/employee_layout.dart';
import 'package:e_presensimobile/features/history/models/attendance_history.dart';
import 'package:flutter/material.dart';

/// "Ringkasan": numbers of days in the selected period, as calculated by the
/// server. Numbers it does not give are "—" ("belum tersedia" when read
/// aloud); nothing is estimated here.
class HistorySummarySection extends StatelessWidget {
  static const _accents = <String, AppAccent>{
    'Hadir': AppAccent.ink,
    'Tepat Waktu': AppAccent.blue,
    'Terlambat': AppAccent.amber,
    'Izin': AppAccent.purple,
    'Cuti': AppAccent.green,
    'Tanpa Keterangan': AppAccent.red,
  };

  static List<String> get metrics => _accents.keys.toList();

  /// Null while loading or after an error.
  final HistorySummary? summary;

  /// The list below explains the error and offers the retry.
  final bool hasError;

  const HistorySummarySection({
    super.key,
    required this.summary,
    required this.hasError,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final isLoading = summary == null && !hasError;
    final color = hasError ? colorScheme.error : colorScheme.onSurfaceVariant;
    final values = [
      summary?.present,
      summary?.onTime,
      summary?.late,
      summary?.permit,
      summary?.leave,
      summary?.absent,
    ];
    final footer = hasError
        ? 'Ringkasan gagal dimuat.'
        : isLoading
        ? 'Memuat ringkasan…'
        : values.contains(null)
        ? 'Angka bertanda — belum tersedia dari server.'
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const DashboardSectionHeader(title: 'Ringkasan'),
        EqualColumns(
          columns: EmployeeLayout.textAdjustedWidth(context) >= 260 ? 2 : 1,
          spacing: AppSpacing.md,
          children: [
            for (final (index, MapEntry(key: label, value: accent))
                in _accents.entries.indexed)
              _MetricTile(
                label: label,
                accent: accent,
                isLoading: isLoading,
                value: values[index],
              ),
          ],
        ),
        if (footer != null) ...[
          const SizedBox(height: AppSpacing.md),
          Semantics(
            container: true,
            liveRegion: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Icon(
                    hasError
                        ? Icons.error_outline_rounded
                        : Icons.info_outline_rounded,
                    size: AppSizes.iconSm,
                    color: color,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    footer,
                    style: textTheme.bodySmall?.copyWith(color: color),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String label;
  final AppAccent accent;
  final bool isLoading;
  final int? value;

  const _MetricTile({
    required this.label,
    required this.accent,
    required this.isLoading,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Semantics(
      container: true,
      label: isLoading
          ? '$label, memuat'
          : value == null
          ? '$label, belum tersedia'
          : '$label, $value hari',
      child: ExcludeSemantics(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: accent.solid,
                        shape: BoxShape.circle,
                      ),
                      child: const SizedBox.square(dimension: AppSpacing.sm),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        label,
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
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
                    value?.toString() ?? '—',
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
