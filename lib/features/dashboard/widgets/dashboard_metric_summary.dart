import 'package:e_presensimobile/app/theme/app_colors.dart';
import 'package:e_presensimobile/features/dashboard/widgets/dashboard_section_state.dart';
import 'package:flutter/material.dart';

class DashboardSummaryMetric {
  final IconData icon;
  final String label;
  final String value;
  final Color iconColor;
  final Color iconBackgroundColor;

  const DashboardSummaryMetric({
    required this.icon,
    required this.label,
    required this.value,
    required this.iconColor,
    required this.iconBackgroundColor,
  });
}

class DashboardMetricSummary extends StatelessWidget {
  final String title;
  final List<DashboardSummaryMetric> metrics;
  final DashboardSectionStatus status;
  final VoidCallback? onRetry;

  const DashboardMetricSummary({
    super.key,
    required this.title,
    required this.metrics,
    required this.status,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final isLoading = status == DashboardSectionStatus.loading;
    final isError = status == DashboardSectionStatus.error;
    final message = switch (status) {
      DashboardSectionStatus.loading => 'Memuat data ringkasan.',
      DashboardSectionStatus.empty =>
        'Nilai akan tampil setelah data API tersedia.',
      DashboardSectionStatus.error =>
        'Ringkasan gagal dimuat. Periksa koneksi, lalu coba lagi.',
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.card,
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: AppColors.primaryNavy,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth < 220 ? 1 : 2;
                const spacing = 12.0;
                final itemWidth = columns == 1
                    ? constraints.maxWidth
                    : (constraints.maxWidth - spacing) / columns;

                return Wrap(
                  spacing: spacing,
                  runSpacing: 16,
                  children: [
                    for (final metric in metrics)
                      SizedBox(
                        width: itemWidth,
                        child: _SummaryMetricItem(metric: metric),
                      ),
                  ],
                );
              },
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Divider(height: 1, color: AppColors.border),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isLoading)
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.primaryRed,
                    ),
                  )
                else
                  Icon(
                    isError ? Icons.error_outline : Icons.info_outline,
                    size: 18,
                    color: isError
                        ? AppColors.primaryRed
                        : AppColors.textSecondary,
                  ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    message,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: AppColors.textSecondary),
                  ),
                ),
              ],
            ),
            if (isError && onRetry != null)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('Coba lagi'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primaryRed,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SummaryMetricItem extends StatelessWidget {
  final DashboardSummaryMetric metric;

  const _SummaryMetricItem({required this.metric});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: metric.iconBackgroundColor,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(metric.icon, size: 19, color: metric.iconColor),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                metric.label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 8),
              Text(
                metric.value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppColors.primaryNavy,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
