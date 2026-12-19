import 'package:e_presensimobile/app/theme/app_status_colors.dart';
import 'package:e_presensimobile/features/requests/models/leave_request.dart';
import 'package:e_presensimobile/shared/widgets/status_pill.dart';
import 'package:flutter/material.dart';

/// Menunggu / Disetujui / Ditolak, the same for employees and reviewers.
class RequestStatusPill extends StatelessWidget {
  final ApprovalStatus status;

  const RequestStatusPill({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppStatusColors.of(context);
    final (icon, background, foreground) = switch (status) {
      ApprovalStatus.pending => (
        Icons.schedule_rounded,
        colors.warningContainer,
        colors.onWarningContainer,
      ),
      ApprovalStatus.approved => (
        Icons.check_circle_outline_rounded,
        colors.successContainer,
        colors.onSuccessContainer,
      ),
      ApprovalStatus.rejected => (
        Icons.cancel_outlined,
        theme.colorScheme.errorContainer,
        theme.colorScheme.onErrorContainer,
      ),
    };

    return StatusPill(
      icon: icon,
      label: status.label,
      background: background,
      foreground: foreground,
    );
  }
}
