import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:e_presensimobile/features/dashboard/widgets/dashboard_section_state.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/dashboard_section_header.dart';
import 'package:flutter/material.dart';

/// "Daftar presensi". Rows are specified in
/// `design-system/e-presensi/pages/riwayat.md` and will be built with the
/// history endpoint; until then this shows the empty, loading or error state.
class HistoryListSection extends StatelessWidget {
  /// Skeleton rows shown while loading.
  static const skeletonRows = 3;

  final DashboardSectionStatus status;
  final VoidCallback? onRetry;

  const HistoryListSection({
    super.key,
    this.status = DashboardSectionStatus.empty,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const DashboardSectionHeader(title: 'Daftar presensi'),
        if (status == DashboardSectionStatus.loading)
          const _LoadingList()
        else
          _Message(status: status, onRetry: onRetry),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  final DashboardSectionStatus status;
  final VoidCallback? onRetry;

  const _Message({required this.status, this.onRetry});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final isError = status == DashboardSectionStatus.error;
    final (title, message) = isError
        ? ('Riwayat gagal dimuat', 'Periksa koneksi, lalu coba lagi.')
        : (
            'Belum ada riwayat presensi',
            'Riwayat presensi akan muncul di sini.',
          );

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
            if (isError && onRetry != null) ...[
              const SizedBox(height: AppSpacing.sm),
              TextButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Coba lagi'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Static skeleton matching the future row layout (date block + two lines).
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
