import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/dashboard_section_header.dart';
import 'package:flutter/material.dart';

/// "Validasi tim" on the pengawas home.
///
/// The pengawas's validation scope and its API are not defined yet. This is
/// a plain notice: no counts, no list, no buttons, and it does not assume
/// which items a pengawas may validate.
class PengawasValidationNotice extends StatelessWidget {
  static const title = 'Validasi belum tersedia';
  static const message =
      'Informasi validasi tim akan tampil di sini setelah alur kerja dan '
      'kewenangan Pengawas ditetapkan serta terhubung ke server.';

  const PengawasValidationNotice({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const DashboardSectionHeader(title: 'Validasi tim'),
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
