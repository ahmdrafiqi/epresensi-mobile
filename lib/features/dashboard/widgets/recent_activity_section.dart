import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:e_presensimobile/features/dashboard/widgets/dashboard_section_state.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/dashboard_section_header.dart';
import 'package:e_presensimobile/shared/widgets/activity.dart';
import 'package:e_presensimobile/shared/widgets/activity_card.dart';
import 'package:flutter/material.dart';

/// Employee "Aktivitas Terbaru" section with loading / empty / error states.
class RecentActivitySection extends StatelessWidget {
  final List<Activity> activities;
  final VoidCallback onSeeAllTap;
  final DashboardSectionStatus? status;
  final VoidCallback? onRetry;

  const RecentActivitySection({
    super.key,
    required this.activities,
    required this.onSeeAllTap,
    this.status,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final contentStatus =
        status ?? (activities.isEmpty ? DashboardSectionStatus.empty : null);
    final hasItems = contentStatus == null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DashboardSectionHeader(
          title: 'Aktivitas Terbaru',
          actionLabel: hasItems ? 'Lihat Semua' : null,
          onActionTap: hasItems ? onSeeAllTap : null,
        ),
        if (contentStatus != null)
          _SectionMessage(status: contentStatus, onRetry: onRetry)
        else
          for (var index = 0; index < activities.length; index++) ...[
            if (index > 0) const SizedBox(height: AppSpacing.itemGap),
            ActivityCard(activity: activities[index]),
          ],
      ],
    );
  }
}

class _SectionMessage extends StatelessWidget {
  final DashboardSectionStatus status;
  final VoidCallback? onRetry;

  const _SectionMessage({required this.status, this.onRetry});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final isError = status == DashboardSectionStatus.error;

    final (title, message) = switch (status) {
      DashboardSectionStatus.loading => (
        'Memuat aktivitas',
        'Mohon tunggu sebentar.',
      ),
      DashboardSectionStatus.empty => (
        'Belum ada aktivitas',
        'Riwayat presensi akan muncul di sini.',
      ),
      DashboardSectionStatus.error => (
        'Aktivitas gagal dimuat',
        'Periksa koneksi, lalu coba muat ulang data.',
      ),
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Semantics(
          container: true,
          liveRegion: true,
          child: Column(
            children: [
              if (status == DashboardSectionStatus.loading)
                const SizedBox.square(
                  dimension: AppSizes.iconLg,
                  child: CircularProgressIndicator.adaptive(strokeWidth: 2),
                )
              else
                Icon(
                  isError ? Icons.error_outline_rounded : Icons.inbox_outlined,
                  size: AppSizes.iconXl,
                  color: isError
                      ? colorScheme.error
                      : colorScheme.onSurfaceVariant,
                ),
              const SizedBox(height: AppSpacing.md),
              Text(
                title,
                textAlign: TextAlign.center,
                style: textTheme.titleSmall?.copyWith(
                  color: colorScheme.secondary,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                message,
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              if (isError && onRetry != null) ...[
                const SizedBox(height: AppSpacing.sm),
                TextButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Coba lagi'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
