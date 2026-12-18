import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:e_presensimobile/features/approval/models/approval_request.dart';
import 'package:e_presensimobile/features/requests/widgets/pending_requests_section.dart';
import 'package:e_presensimobile/features/requests/widgets/request_form_parts.dart';
import 'package:flutter/material.dart';

/// Confirms a decision and asks for an optional note. Returns the note (may
/// be empty), or null when cancelled.
Future<String?> showDecisionSheet(
  BuildContext context, {
  required ApprovalRequest request,
  required bool approve,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    // Above the floating navigation bar.
    useRootNavigator: true,
    constraints: const BoxConstraints(maxWidth: 640),
    builder: (_) => _DecisionSheet(request: request, approve: approve),
  );
}

class _DecisionSheet extends StatefulWidget {
  final ApprovalRequest request;
  final bool approve;

  const _DecisionSheet({required this.request, required this.approve});

  @override
  State<_DecisionSheet> createState() => _DecisionSheetState();
}

class _DecisionSheetState extends State<_DecisionSheet> {
  /// The server allows 500.
  static const _noteMaxLength = 250;

  final _noteController = TextEditingController();

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final approve = widget.approve;
    final item = widget.request;
    final media = MediaQuery.of(context);

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.lg + media.viewInsets.bottom + media.padding.bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              approve ? 'Setujui pengajuan?' : 'Tolak pengajuan?',
              style: theme.textTheme.titleLarge,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '${item.employeeName} · ${item.request.type}, '
            '${PendingRequestsSection.dateRange(item.request.from, item.request.to)}. '
            '${approve ? 'Kuota cuti atau izin pemohon akan dipotong sesuai hari kerja. ' : ''}'
            'Keputusan tidak dapat diubah dari aplikasi.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const RequestFieldLabel('Catatan (opsional)'),
          Semantics(
            label: 'Catatan, opsional',
            child: TextField(
              controller: _noteController,
              minLines: 2,
              maxLines: 4,
              maxLength: _noteMaxLength,
              textCapitalization: TextCapitalization.sentences,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          RequestButtonBox(
            minHeight: AppSizes.buttonHeightLarge,
            child: FilledButton(
              style: approve
                  ? null
                  : FilledButton.styleFrom(
                      backgroundColor: colorScheme.error,
                      foregroundColor: colorScheme.onError,
                    ),
              onPressed: () =>
                  Navigator.of(context).pop(_noteController.text.trim()),
              child: Text(approve ? 'Ya, setujui' : 'Ya, tolak'),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          RequestButtonBox(
            child: TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Batal'),
            ),
          ),
        ],
      ),
    );
  }
}
