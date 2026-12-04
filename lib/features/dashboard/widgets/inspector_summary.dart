import 'package:e_presensimobile/app/theme/app_colors.dart';
import 'package:e_presensimobile/features/dashboard/widgets/dashboard_metric_summary.dart';
import 'package:e_presensimobile/features/dashboard/widgets/dashboard_section_state.dart';
import 'package:flutter/material.dart';

class InspectorSummary extends StatelessWidget {
  final DashboardSectionStatus status;
  final VoidCallback? onRetry;

  const InspectorSummary({
    super.key,
    this.status = DashboardSectionStatus.empty,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return DashboardMetricSummary(
      title: 'Ringkasan Karyawan',
      status: status,
      onRetry: onRetry,
      metrics: const [
        DashboardSummaryMetric(
          icon: Icons.pending_actions,
          label: 'Menunggu validasi',
          value: '—',
          iconColor: AppColors.warning,
          iconBackgroundColor: Color(0xFFFEF3C7),
        ),
        DashboardSummaryMetric(
          icon: Icons.more_time,
          label: 'Lembur',
          value: '—',
          iconColor: AppColors.overtimeBlue,
          iconBackgroundColor: AppColors.overtimeBlueSoft,
        ),
        DashboardSummaryMetric(
          icon: Icons.flight_takeoff_outlined,
          label: 'Kunjungan dinas',
          value: '—',
          iconColor: AppColors.attendanceOrange,
          iconBackgroundColor: AppColors.attendanceOrangeSoft,
        ),
        DashboardSummaryMetric(
          icon: Icons.event_busy_outlined,
          label: 'Karyawan cuti & izin',
          value: '—',
          iconColor: AppColors.primaryRed,
          iconBackgroundColor: AppColors.historyRedSoft,
        ),
      ],
    );
  }
}
