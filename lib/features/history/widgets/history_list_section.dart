import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/dashboard_section_header.dart';
import 'package:e_presensimobile/features/history/models/attendance_history.dart';
import 'package:flutter/material.dart';

/// Header of "Daftar presensi" with its loading, empty or error state. The
/// page shows the rows below it, so that long lists are built lazily.
class HistoryListSection extends StatelessWidget {
  /// Skeleton rows shown while loading.
  static const skeletonRows = 3;

  /// Null while loading or after an error.
  final List<HistoryDay>? days;
  final String? errorMessage;
  final String retryLabel;
  final VoidCallback onRetry;

  const HistoryListSection({
    super.key,
    required this.days,
    required this.errorMessage,
    required this.retryLabel,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final error = errorMessage;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const DashboardSectionHeader(title: 'Daftar presensi'),
        if (error != null)
          _Message(
            isError: true,
            title: 'Riwayat gagal dimuat',
            message: error,
            action: TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(retryLabel),
            ),
          )
        else if (days == null)
          const _LoadingList()
        else if (days!.isEmpty)
          const _Message(
            title: 'Belum ada riwayat presensi',
            message: 'Tidak ada catatan pada periode ini.',
          ),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  final bool isError;
  final String title;
  final String message;
  final Widget? action;

  const _Message({
    this.isError = false,
    required this.title,
    required this.message,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      semanticContainer: false,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          children: [
            Semantics(
              container: true,
              liveRegion: isError,
              child: Column(
                children: [
                  ExcludeSemantics(
                    child: Icon(
                      isError
                          ? Icons.error_outline_rounded
                          : Icons.inbox_outlined,
                      size: AppSizes.iconXl,
                      color: isError
                          ? colorScheme.error
                          : colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: textTheme.titleSmall?.copyWith(
                      color: colorScheme.secondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (action != null) ...[
              const SizedBox(height: AppSpacing.sm),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

/// Static skeleton standing in for the first rows.
/// No shimmer: nothing animates, so reduced motion needs no special case.
class _LoadingList extends StatelessWidget {
  const _LoadingList();

  @override
  Widget build(BuildContext context) {
    final fill = Theme.of(context).colorScheme.surfaceContainer;
    Widget bar(double widthFactor) => FractionallySizedBox(
      alignment: AlignmentDirectional.centerStart,
      widthFactor: widthFactor,
      child: Container(
        height: AppSpacing.md,
        decoration: BoxDecoration(color: fill, borderRadius: AppRadius.chip),
      ),
    );

    return Semantics(
      container: true,
      liveRegion: true,
      label: 'Memuat riwayat presensi',
      child: ExcludeSemantics(
        child: Card(
          child: Column(
            children: [
              for (
                var index = 0;
                index < HistoryListSection.skeletonRows;
                index++
              ) ...[
                if (index > 0) const Divider(height: 1),
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: AppSizes.listTileMinHeight,
                  ),
                  child: Padding(
                    padding: AppSpacing.card,
                    child: Row(
                      children: [
                        Container(
                          width: AppSizes.iconContainer,
                          height: AppSizes.iconContainer,
                          decoration: BoxDecoration(
                            color: fill,
                            borderRadius: AppRadius.control,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              bar(0.6),
                              const SizedBox(height: AppSpacing.sm),
                              bar(0.4),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
