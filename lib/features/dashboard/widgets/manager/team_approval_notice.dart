import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/dashboard_section_header.dart';
import 'package:flutter/material.dart';

/// "Persetujuan tim" on the manager home.
///
/// There is no team-approval endpoint yet, so this is a plain notice: no
/// counts, no list, no buttons. It must not claim that nothing is pending.
class TeamApprovalNotice extends StatelessWidget {
  static const title = 'Persetujuan belum tersedia';
  static const message =
      'Pengajuan cuti, izin, dan lembur tim akan tampil di sini setelah '
      'fitur persetujuan terhubung ke server.';

  const TeamApprovalNotice({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const DashboardSectionHeader(title: 'Persetujuan tim'),
        Semantics(
          container: true,
          label: '$title. $message',
          excludeSemantics: true,
          child: Card(
            child: Padding(
              padding: AppSpacing.card,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: textTheme.titleSmall?.copyWith(
                      color: colorScheme.secondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    message,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
