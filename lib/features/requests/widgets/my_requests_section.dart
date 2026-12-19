import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:e_presensimobile/features/attendance/widgets/attendance_steps_card.dart';
import 'package:e_presensimobile/features/requests/data/request_attachment_service.dart';
import 'package:e_presensimobile/features/requests/models/leave_request.dart';
import 'package:e_presensimobile/features/requests/widgets/request_status_pill.dart';
import 'package:e_presensimobile/features/requests/widgets/view_attachment_button.dart';
import 'package:e_presensimobile/shared/formatting/indonesian_date.dart';
import 'package:flutter/material.dart';

/// "Pengajuan saya": the user's own requests with their status, newest first.
class MyRequestsSection extends StatefulWidget {
  /// Rows shown before "Lihat semua".
  static const collapsedCount = 5;

  /// Null while loading or after an error.
  final List<SubmittedRequest>? requests;
  final String? error;
  final VoidCallback onRetry;
  final RequestAttachmentService? attachmentService;

  const MyRequestsSection({
    super.key,
    required this.requests,
    required this.error,
    required this.onRetry,
    this.attachmentService,
  });

  @override
  State<MyRequestsSection> createState() => _MyRequestsSectionState();
}

class _MyRequestsSectionState extends State<MyRequestsSection> {
  bool _showAll = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final items = widget.requests;
    final error = widget.error;
    final visible = _showAll
        ? items
        : items?.take(MyRequestsSection.collapsedCount).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Pengajuan saya',
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.secondary,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (error != null)
          AttendanceInlineMessage(
            message: error,
            tone: AttendanceMessageTone.error,
            actions: [
              TextButton.icon(
                onPressed: widget.onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Coba lagi'),
              ),
            ],
          )
        else
          Card(
            semanticContainer: false,
            child: visible == null || visible.isEmpty
                ? Padding(
                    padding: AppSpacing.card,
                    child: Text(
                      visible == null
                          ? 'Memuat pengajuan…'
                          : 'Belum ada pengajuan.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (index, item) in visible.indexed) ...[
                        if (index > 0) const Divider(height: 1),
                        _RequestRow(
                          item: item,
                          attachmentService: widget.attachmentService,
                        ),
                      ],
                    ],
                  ),
          ),
        if (error == null &&
            items != null &&
            items.length > MyRequestsSection.collapsedCount)
          TextButton(
            onPressed: () => setState(() => _showAll = !_showAll),
            child: Text(
              _showAll ? 'Tampilkan lebih sedikit' : 'Lihat semua',
              textAlign: TextAlign.center,
            ),
          ),
      ],
    );
  }
}

class _RequestRow extends StatelessWidget {
  final SubmittedRequest item;
  final RequestAttachmentService? attachmentService;

  const _RequestRow({required this.item, required this.attachmentService});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final request = item.request;
    final details = [
      IndonesianDate.range(request.from, request.to),
      if (request.reason.isNotEmpty) request.reason,
      if (item.attachmentName case final name?) 'Lampiran: $name',
      if (item.reviewerName case final name?) 'Diputuskan oleh $name',
      if (item.reviewNote case final note?) 'Catatan: $note',
    ];

    return Padding(
      padding: AppSpacing.card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // The pill moves below the title when both do not fit.
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      request.type,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: theme.colorScheme.secondary,
                      ),
                    ),
                    RequestStatusPill(status: item.status),
                  ],
                ),
                for (final detail in details) ...[
                  const SizedBox(height: AppSpacing.xxs),
                  Text(detail, style: muted),
                ],
              ],
            ),
          ),
          if (item.attachmentName case final name?)
            ViewAttachmentButton(
              requestId: item.id,
              name: name,
              service: attachmentService,
            ),
        ],
      ),
    );
  }
}
