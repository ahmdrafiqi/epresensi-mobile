import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/dashboard_section_header.dart';
import 'package:e_presensimobile/features/requests/widgets/request_form_parts.dart';
import 'package:flutter/material.dart';

/// Home section that opens the approval list (manager and pengawas).
///
/// It shows no count: the list is loaded only when it is opened.
class ApprovalShortcut extends StatelessWidget {
  static const message =
      'Periksa pengajuan cuti dan izin, lalu setujui atau '
      'tolak.';

  final String title;
  final String buttonLabel;
  final VoidCallback onOpen;

  const ApprovalShortcut({
    super.key,
    required this.title,
    required this.buttonLabel,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DashboardSectionHeader(title: title),
        Card(
          semanticContainer: false,
          child: Padding(
            padding: AppSpacing.card,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  message,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                RequestButtonBox(
                  child: OutlinedButton(
                    onPressed: onOpen,
                    child: Text(buttonLabel, textAlign: TextAlign.center),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
