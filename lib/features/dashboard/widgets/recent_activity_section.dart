import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:e_presensimobile/features/auth/presentation/sign_in_again.dart';
import 'package:e_presensimobile/features/dashboard/widgets/dashboard_section_state.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/dashboard_section_header.dart';
import 'package:e_presensimobile/features/history/data/history_service.dart';
import 'package:e_presensimobile/features/history/models/attendance_history.dart';
import 'package:e_presensimobile/features/history/models/history_period.dart';
import 'package:e_presensimobile/features/history/widgets/history_day_card.dart';
import 'package:e_presensimobile/shared/data/api_client.dart';
import 'package:e_presensimobile/shared/widgets/staggered_entrance_list.dart';
import 'package:flutter/material.dart';

/// Employee "Aktivitas Terbaru": the latest attendance days, from the same
/// source as Riwayat.
class RecentActivitySection extends StatefulWidget {
  static const _days = 30;
  static const maxItems = 5;

  final VoidCallback onSeeAllTap;
  final HistoryService? service;
  final DateTime Function() now;

  const RecentActivitySection({
    super.key,
    required this.onSeeAllTap,
    this.service,
    this.now = DateTime.now,
  });

  @override
  State<RecentActivitySection> createState() => _RecentActivitySectionState();
}

class _RecentActivitySectionState extends State<RecentActivitySection> {
  late final HistoryService _service = widget.service ?? ApiHistoryService();

  /// Both null while loading.
  List<HistoryDay>? _items;
  ApiException? _error;

  /// Latest request; older answers are ignored.
  int _request = 0;

  bool _isInitialized = false;
  int? _activationToken;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final token = StaggeredTabActivationScope.maybeOf(context);
    // Also when Beranda is opened again: there may be new attendance.
    if (!_isInitialized || token != _activationToken) _load();
    _isInitialized = true;
    _activationToken = token;
  }

  /// Loaded items stay visible while they are loaded again.
  Future<void> _load() async {
    final request = ++_request;
    final now = widget.now();
    setState(() => _error = null);
    List<HistoryDay>? items;
    ApiException? error;
    try {
      final history = await _service.getHistory(
        HistoryDateRange(
          DateTime(
            now.year,
            now.month,
            now.day - RecentActivitySection._days + 1,
          ),
          DateTime(now.year, now.month, now.day),
        ),
      );
      items = history.days.take(RecentActivitySection.maxItems).toList();
    } on ApiException catch (failure) {
      error = failure;
    }
    if (!mounted || request != _request) return;
    setState(() {
      _items = items;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    final error = _error;
    final hasItems = error == null && items != null && items.isNotEmpty;
    final signedOut = error?.kind == ApiErrorKind.signedOut;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DashboardSectionHeader(
          title: 'Aktivitas Terbaru',
          actionLabel: hasItems ? 'Lihat Semua' : null,
          onActionTap: hasItems ? widget.onSeeAllTap : null,
        ),
        if (hasItems)
          for (final (index, day) in items.indexed) ...[
            if (index > 0) const SizedBox(height: AppSpacing.itemGap),
            HistoryDayCard(day: day),
          ]
        else if (error != null)
          _SectionMessage(
            status: DashboardSectionStatus.error,
            title: 'Aktivitas gagal dimuat',
            message: error.message,
            retryLabel: signedOut ? 'Login ulang' : 'Coba lagi',
            onRetry: signedOut ? () => signInAgain(context) : _load,
          )
        else if (items == null)
          const _SectionMessage(
            status: DashboardSectionStatus.loading,
            title: 'Memuat aktivitas',
            message: 'Mohon tunggu sebentar.',
          )
        else
          const _SectionMessage(
            status: DashboardSectionStatus.empty,
            title: 'Belum ada aktivitas',
            message:
                'Tidak ada catatan presensi dalam '
                '${RecentActivitySection._days} hari terakhir.',
          ),
      ],
    );
  }
}

class _SectionMessage extends StatelessWidget {
  final DashboardSectionStatus status;
  final String title;
  final String message;
  final String retryLabel;
  final VoidCallback? onRetry;

  const _SectionMessage({
    required this.status,
    required this.title,
    required this.message,
    this.retryLabel = 'Coba lagi',
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final isError = status == DashboardSectionStatus.error;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Semantics(
          container: true,
          liveRegion: true,
          child: Column(
            children: [
              if (status == DashboardSectionStatus.loading)
                const SizedBox.square(
                  dimension: AppSizes.iconLg,
                  child: CircularProgressIndicator.adaptive(strokeWidth: 2),
                )
              else
                Icon(
                  isError ? Icons.error_outline_rounded : Icons.inbox_outlined,
                  size: AppSizes.iconXl,
                  color: isError
                      ? colorScheme.error
                      : colorScheme.onSurfaceVariant,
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
              if (isError && onRetry != null) ...[
                const SizedBox(height: AppSpacing.sm),
                TextButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(retryLabel),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
