import 'package:e_presensimobile/features/dashboard/widgets/dashboard_section_state.dart';
import 'package:e_presensimobile/shared/widgets/activity.dart';
import 'package:e_presensimobile/shared/widgets/activity_card.dart';
import 'package:e_presensimobile/shared/widgets/section_title.dart';
import 'package:flutter/material.dart';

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

    return Column(
      children: [
        SectionTitle(
          title: 'Aktivitas Terbaru',
          actionLabel: activities.isEmpty ? null : 'Lihat Semua',
          onActionTap: activities.isEmpty ? null : onSeeAllTap,
        ),
        if (contentStatus != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: DashboardSectionState(
              status: contentStatus,
              title: switch (contentStatus) {
                DashboardSectionStatus.loading => 'Memuat aktivitas',
                DashboardSectionStatus.empty => 'Belum ada aktivitas',
                DashboardSectionStatus.error => 'Aktivitas gagal dimuat',
              },
              message: switch (contentStatus) {
                DashboardSectionStatus.loading => 'Mohon tunggu sebentar.',
                DashboardSectionStatus.empty =>
                  'Aktivitas presensi terbaru akan tampil di sini.',
                DashboardSectionStatus.error =>
                  'Periksa koneksi, lalu coba muat ulang data.',
              },
              onRetry: onRetry,
            ),
          ),
        if (contentStatus == null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                for (var index = 0; index < activities.length; index++) ...[
                  if (index > 0) const SizedBox(height: 12),
                  ActivityCard(activity: activities[index]),
                ],
              ],
            ),
          ),
      ],
    );
  }
}
