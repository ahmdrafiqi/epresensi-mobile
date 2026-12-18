import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:e_presensimobile/app/theme/app_status_colors.dart';
import 'package:e_presensimobile/features/attendance/widgets/attendance_steps_card.dart';
import 'package:e_presensimobile/features/requests/models/leave_request.dart';
import 'package:e_presensimobile/shared/formatting/indonesian_date.dart';
import 'package:flutter/material.dart';

/// "Menunggu persetujuan": the user's requests without a decision yet.
///
/// The server does not let employees read decided requests, which the note
/// under the list says.
class PendingRequestsSection extends StatelessWidget {
  /// Null while loading or after an error.
  final List<LeaveRequest>? requests;
  final String? error;
  final VoidCallback onRetry;

  const PendingRequestsSection({
    super.key,
    required this.requests,
    required this.error,
    required this.onRetry,
  });

  static String dateRange(DateTime from, DateTime to) => from == to
      ? IndonesianDate.date(from)
      : '${IndonesianDate.date(from)} – ${IndonesianDate.date(to)}';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final items = requests;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Menunggu persetujuan',
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.secondary,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (error != null)
          AttendanceInlineMessage(
            message: error!,
            tone: AttendanceMessageTone.error,
            actions: [
              TextButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Coba lagi'),
              ),
            ],
          )
        else
          Card(
            semanticContainer: false,
            child: items == null || items.isEmpty
                ? Padding(
                    padding: AppSpacing.card,
                    child: Text(
                      items == null
                          ? 'Memuat pengajuan…'
                          : 'Tidak ada pengajuan yang menunggu.',
                      style: muted,
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (index, request) in items.indexed) ...[
                        if (index > 0) const Divider(height: 1),
                        _RequestRow(request: request),
                      ],
                    ],
                  ),
          ),
        if (error == null && items != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Pengajuan yang sudah disetujui atau ditolak belum dapat dilihat '
            'di aplikasi.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

class _RequestRow extends StatelessWidget {
  final LeaveRequest request;

  const _RequestRow({required this.request});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    return MergeSemantics(
      child: Padding(
        padding: AppSpacing.card,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.schedule_rounded,
              size: AppSizes.iconMd,
              color: AppStatusColors.of(context).warning,
              semanticLabel: 'Menunggu',
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    request.type,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: theme.colorScheme.secondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    PendingRequestsSection.dateRange(request.from, request.to),
                    style: muted,
                  ),
                  if (request.reason.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xxs),
                    Text(request.reason, style: muted),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
