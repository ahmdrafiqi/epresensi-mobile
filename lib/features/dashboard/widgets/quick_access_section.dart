import 'package:e_presensimobile/app/theme/app_colors.dart';
import 'package:e_presensimobile/shared/widgets/quick_access_button.dart';
import 'package:e_presensimobile/shared/widgets/section_title.dart';
import 'package:flutter/material.dart';

class QuickAccessSection extends StatelessWidget {
  final VoidCallback onNavigateToAttendance;
  final VoidCallback onNavigateToRequests;
  final VoidCallback onNavigateToHistory;

  const QuickAccessSection({
    super.key,
    required this.onNavigateToAttendance,
    required this.onNavigateToRequests,
    required this.onNavigateToHistory,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SectionTitle(title: 'Akses Cepat'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                child: QuickAccessButton(
                  icon: Icons.fact_check_outlined,
                  label: 'Absensi',
                  iconColor: AppColors.attendanceOrange,
                  iconBackgroundColor: AppColors.attendanceOrangeSoft,
                  onTap: onNavigateToAttendance,
                ),
              ),
              Expanded(
                child: QuickAccessButton(
                  icon: Icons.event_available_outlined,
                  label: 'Cuti',
                  iconColor: AppColors.leaveGreen,
                  iconBackgroundColor: AppColors.leaveGreenSoft,
                  onTap: onNavigateToRequests,
                ),
              ),
              Expanded(
                child: QuickAccessButton(
                  icon: Icons.more_time,
                  label: 'Lembur',
                  iconColor: AppColors.overtimeBlue,
                  iconBackgroundColor: AppColors.overtimeBlueSoft,
                  onTap: onNavigateToRequests,
                ),
              ),
              Expanded(
                child: QuickAccessButton(
                  icon: Icons.history,
                  label: 'Riwayat',
                  iconColor: AppColors.primaryRed,
                  iconBackgroundColor: AppColors.historyRedSoft,
                  onTap: onNavigateToHistory,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
