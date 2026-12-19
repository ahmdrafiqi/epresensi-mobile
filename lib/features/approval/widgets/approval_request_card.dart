import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:e_presensimobile/app/theme/app_theme.dart';
import 'package:e_presensimobile/features/approval/models/approval_request.dart';
import 'package:e_presensimobile/features/attendance/widgets/attendance_steps_card.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/employee_layout.dart';
import 'package:e_presensimobile/features/requests/data/request_attachment_service.dart';
import 'package:e_presensimobile/features/requests/widgets/request_form_parts.dart';
import 'package:e_presensimobile/features/requests/widgets/request_status_pill.dart';
import 'package:e_presensimobile/features/requests/widgets/view_attachment_button.dart';
import 'package:e_presensimobile/shared/formatting/indonesian_date.dart';
import 'package:e_presensimobile/shared/widgets/button_loading_indicator.dart';
import 'package:flutter/material.dart';

/// One request with its status and, while it waits, the two decisions.
class ApprovalRequestCard extends StatelessWidget {
  final ApprovalRequest item;

  /// The user's own request; somebody else has to decide on it.
  final bool isOwn;

  /// A decision on this request is being sent.
  final bool isBusy;
  final String? error;
  final RequestAttachmentService? attachmentService;

  /// Null disables both buttons.
  final void Function(bool approve)? onDecide;

  const ApprovalRequestCard({
    super.key,
    required this.item,
    required this.isOwn,
    required this.isBusy,
    required this.error,
    required this.onDecide,
    this.attachmentService,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final request = item.request;
    final attachmentName = item.attachmentName;

    return Card(
      semanticContainer: false,
      child: Padding(
        padding: AppSpacing.card,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.employeeName.isEmpty
                        ? 'NOPEK ${item.nopek}'
                        : item.employeeName,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: theme.colorScheme.secondary,
                    ),
                  ),
                  if (item.employeeName.isNotEmpty)
                    Text(
                      'NOPEK ${item.nopek}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  const SizedBox(height: AppSpacing.sm),
                  RequestStatusPill(status: item.status),
                  const SizedBox(height: AppSpacing.md),
                  Text(request.type, style: theme.textTheme.labelLarge),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    IndonesianDate.range(request.from, request.to),
                    style: muted,
                  ),
                  if (request.reason.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xxs),
                    Text('Alasan: ${request.reason}', style: muted),
                  ],
                  if (attachmentName != null) ...[
                    const SizedBox(height: AppSpacing.xxs),
                    Text('Lampiran: $attachmentName', style: muted),
                  ],
                ],
              ),
            ),
            if (attachmentName != null)
              ViewAttachmentButton(
                requestId: item.id,
                name: attachmentName,
                service: attachmentService,
              ),
            if (error != null) ...[
              const SizedBox(height: AppSpacing.md),
              AttendanceInlineMessage(
                message: error!,
                tone: AttendanceMessageTone.error,
              ),
            ],
            if (item.status == ApprovalStatus.pending) ...[
              const SizedBox(height: AppSpacing.lg),
              if (isOwn)
                Text(
                  'Ini pengajuan Anda sendiri, jadi harus diputuskan orang '
                  'lain.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                )
              else
                _buildActions(context),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildActions(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final decide = onDecide;

    if (isBusy) {
      return RequestButtonBox(
        child: FilledButton(
          onPressed: null,
          style: AppTheme.loadingButtonStyle,
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox.square(
                dimension: AppSizes.iconMd,
                child: ButtonLoadingIndicator(),
              ),
              SizedBox(width: AppSpacing.sm),
              Flexible(child: Text('Mengirim keputusan…')),
            ],
          ),
        ),
      );
    }

    final name = item.employeeName;
    final reject = RequestButtonBox(
      child: OutlinedButton(
        onPressed: decide == null ? null : () => decide(false),
        style: OutlinedButton.styleFrom(foregroundColor: colorScheme.error),
        child: Text('Tolak', semanticsLabel: 'Tolak pengajuan $name'),
      ),
    );
    final approve = RequestButtonBox(
      child: FilledButton(
        onPressed: decide == null ? null : () => decide(true),
        child: Text('Setujui', semanticsLabel: 'Setujui pengajuan $name'),
      ),
    );

    // Side by side while both labels fit.
    if (EmployeeLayout.textAdjustedWidth(context) < 240) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          approve,
          const SizedBox(height: AppSpacing.sm),
          reject,
        ],
      );
    }
    return Row(
      children: [
        Expanded(child: reject),
        const SizedBox(width: AppSpacing.md),
        Expanded(child: approve),
      ],
    );
  }
}
