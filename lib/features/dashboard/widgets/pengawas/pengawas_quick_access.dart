import 'package:e_presensimobile/app/theme/app_accent.dart';
import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/dashboard_section_header.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/employee_layout.dart';
import 'package:e_presensimobile/features/dashboard/widgets/quick_access_section.dart';
import 'package:flutter/material.dart';

/// "Akses Cepat" for the pengawas: Absensi and Riwayat only (no Cuti/Izin
/// until the company policy for pengawas requests is confirmed).
///
/// Built from the shared [QuickActionTile] and [EqualColumns], unchanged.
class PengawasQuickAccess extends StatelessWidget {
  final VoidCallback onNavigateToAttendance;
  final VoidCallback onNavigateToHistory;

  const PengawasQuickAccess({
    super.key,
    required this.onNavigateToAttendance,
    required this.onNavigateToHistory,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const DashboardSectionHeader(title: 'Akses Cepat'),
        EqualColumns(
          // Two tiles side by side; stacked when very large text leaves too
          // little width for a label.
          columns: EmployeeLayout.textAdjustedWidth(context) >= 130 ? 2 : 1,
          spacing: AppSpacing.sm,
          children: [
            QuickActionTile(
              icon: Icons.fact_check_outlined,
              label: 'Absensi',
              accent: AppAccent.blue,
              onTap: onNavigateToAttendance,
            ),
            QuickActionTile(
              icon: Icons.history_rounded,
              label: 'Riwayat',
              accent: AppAccent.amber,
              onTap: onNavigateToHistory,
            ),
          ],
        ),
      ],
    );
  }
}
