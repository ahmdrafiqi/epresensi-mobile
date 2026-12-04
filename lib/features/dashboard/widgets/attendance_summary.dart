import 'package:e_presensimobile/app/theme/app_colors.dart';
import 'package:e_presensimobile/features/dashboard/widgets/dashboard_metric_summary.dart';
import 'package:e_presensimobile/features/dashboard/widgets/dashboard_section_state.dart';
import 'package:flutter/material.dart';

class AttendanceSummary extends StatelessWidget {
  final DashboardSectionStatus status;
  final VoidCallback? onRetry;

  const AttendanceSummary({
    super.key,
    this.status = DashboardSectionStatus.empty,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return DashboardMetricSummary(
      title: 'Ringkasan Kehadiran',
      status: status,
      onRetry: onRetry,
      metrics: const [
        DashboardSummaryMetric(
          icon: Icons.percent,
          label: 'Rasio kehadiran',
          value: '—',
          iconColor: AppColors.success,
          iconBackgroundColor: Color(0xFFDCFCE7),
        ),
        DashboardSummaryMetric(
          icon: Icons.event_available_outlined,
          label: 'Sisa cuti tahunan',
          value: '—',
          iconColor: AppColors.leaveGreen,
          iconBackgroundColor: AppColors.leaveGreenSoft,
        ),
        DashboardSummaryMetric(
          icon: Icons.more_time,
          label: 'Total lembur',
          value: '—',
          iconColor: AppColors.overtimeBlue,
          iconBackgroundColor: AppColors.overtimeBlueSoft,
        ),
        DashboardSummaryMetric(
          icon: Icons.history,
          label: 'Absensi terakhir',
          value: '—',
          iconColor: AppColors.attendanceOrange,
          iconBackgroundColor: AppColors.attendanceOrangeSoft,
        ),
      ],
    );
  }
}
