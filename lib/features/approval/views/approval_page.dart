import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/employee_layout.dart';
import 'package:e_presensimobile/features/notifications/widgets/notification_header_button.dart';
import 'package:e_presensimobile/shared/widgets/app_page_header.dart';
import 'package:flutter/material.dart';

/// "Validasi" tab of the pengawas dashboard.
///
/// The validation workflow, the pengawas's authority and the server API are
/// not defined yet, so this page only says so. No list, counts or actions.
/// See `design-system/e-presensi/pages/dashboard-pengawas.md`.
class ApprovalPage extends StatelessWidget {
  static const title = 'Fitur validasi tim belum tersedia.';
  static const message =
      'Informasi pengajuan dan proses validasi akan ditampilkan setelah alur '
      'kerja serta kewenangan Pengawas ditetapkan dan terhubung ke server.';

  const ApprovalPage({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final gutter = EmployeeLayout.gutter(context);

    return CustomScrollView(
      slivers: [
        const AppPageHeader(
          key: ValueKey('validation-header'),
          title: 'Validasi',
          centerTitle: true,
          actions: [
            Padding(
              padding: EdgeInsetsDirectional.only(end: AppSpacing.sm),
              child: NotificationHeaderButton(),
            ),
          ],
        ),
        SliverToBoxAdapter(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: EmployeeLayout.maxContentWidth,
              ),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  gutter,
                  AppSpacing.lg,
                  gutter,
                  AppSpacing.xxl,
                ),
                child: Semantics(
                  container: true,
                  label: '$title $message',
                  excludeSemantics: true,
                  child: Card(
                    child: Padding(
                      padding: AppSpacing.card,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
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
              ),
            ),
          ),
        ),
      ],
    );
  }
}
