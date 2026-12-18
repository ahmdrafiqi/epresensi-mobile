import 'package:e_presensimobile/app/theme/app_accent.dart';
import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/dashboard_section_header.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/employee_layout.dart';
import 'package:flutter/material.dart';

/// Employee quick actions. Only destinations that exist in the app:
/// Absensi → Presensi tab, Cuti and Izin → Pengajuan tab (which supports
/// exactly these two types), Riwayat → Riwayat tab.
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
    final actions = [
      QuickActionTile(
        icon: Icons.fact_check_outlined,
        label: 'Absensi',
        accent: AppAccent.blue,
        onTap: onNavigateToAttendance,
      ),
      QuickActionTile(
        icon: Icons.event_available_outlined,
        label: 'Cuti',
        accent: AppAccent.green,
        onTap: onNavigateToRequests,
      ),
      QuickActionTile(
        icon: Icons.event_note_outlined,
        label: 'Izin',
        accent: AppAccent.purple,
        onTap: onNavigateToRequests,
      ),
      QuickActionTile(
        icon: Icons.history_rounded,
        label: 'Riwayat',
        accent: AppAccent.amber,
        onTap: onNavigateToHistory,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const DashboardSectionHeader(title: 'Akses Cepat'),
        EqualColumns(
          // One row of four when labels fit at the current text scale,
          // otherwise a 2x2 grid so words never break mid-label.
          columns: EmployeeLayout.textAdjustedWidth(context) >= 260 ? 4 : 2,
          spacing: AppSpacing.sm,
          children: actions,
        ),
      ],
    );
  }
}

/// Quick action: [accent] icon on its soft container, label below.
class QuickActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final AppAccent accent;

  const QuickActionTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.accent = AppAccent.ink,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    // excludeSemantics also drops the InkWell's tap action, so the node needs
    // its own onTap for screen readers (TalkBack / VoiceOver double tap).
    return Semantics(
      button: true,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: colorScheme.surface,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.cardRadius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSizes.minTouchTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xs,
                vertical: AppSpacing.md,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: AppSizes.iconContainer,
                    height: AppSizes.iconContainer,
                    decoration: BoxDecoration(
                      color: accent.soft,
                      borderRadius: AppRadius.control,
                    ),
                    child: Icon(
                      icon,
                      size: AppSizes.iconLg,
                      color: accent.solid,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: textTheme.labelMedium?.copyWith(
                      color: colorScheme.secondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
