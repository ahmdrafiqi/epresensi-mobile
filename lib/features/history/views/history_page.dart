import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:e_presensimobile/features/dashboard/widgets/dashboard_section_state.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/employee_layout.dart';
import 'package:e_presensimobile/features/history/models/history_period.dart';
import 'package:e_presensimobile/features/history/widgets/history_list_section.dart';
import 'package:e_presensimobile/features/history/widgets/history_period_selector.dart';
import 'package:e_presensimobile/features/history/widgets/history_summary_section.dart';
import 'package:e_presensimobile/features/notifications/widgets/notification_header_button.dart';
import 'package:e_presensimobile/shared/widgets/app_page_header.dart';
import 'package:e_presensimobile/shared/widgets/staggered_entrance_list.dart';
import 'package:flutter/material.dart';

/// Riwayat tab, shared by the pekerja, manager and pengawas dashboards.
///
/// There is no history endpoint yet: both sections default to their empty
/// state. [summaryStatus] / [listStatus] and [onRetry] let a future data
/// source show loading and error states without changing this layout.
class HistoryPage extends StatefulWidget {
  final DashboardSectionStatus summaryStatus;
  final DashboardSectionStatus listStatus;
  final VoidCallback? onRetry;

  /// Device clock used for the period range; injectable for tests.
  final DateTime Function() now;

  const HistoryPage({
    super.key,
    this.summaryStatus = DashboardSectionStatus.empty,
    this.listStatus = DashboardSectionStatus.empty,
    this.onRetry,
    this.now = DateTime.now,
  });

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  HistoryPeriod _selectedPeriod = HistoryPeriod.week;

  @override
  Widget build(BuildContext context) {
    final gutter = EmployeeLayout.gutter(context);

    return CustomScrollView(
      slivers: [
        const AppPageHeader(
          title: 'Riwayat',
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
                child: StaggeredEntranceList(
                  children: [
                    _buildPeriod(context),
                    HistorySummarySection(
                      status: widget.summaryStatus,
                      onRetry: widget.onRetry,
                    ),
                    HistoryListSection(
                      status: widget.listStatus,
                      onRetry: widget.onRetry,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPeriod(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final range = _selectedPeriod.rangeFor(widget.now());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HistoryPeriodSelector(
          selected: _selectedPeriod,
          onChanged: (period) => setState(() => _selectedPeriod = period),
        ),
        const SizedBox(height: AppSpacing.md),
        // Announced when the period changes.
        Semantics(
          container: true,
          liveRegion: true,
          label: '${_selectedPeriod.currentLabel}, ${range.formatSpoken()}',
          child: ExcludeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _selectedPeriod.currentLabel,
                  style: textTheme.titleSmall?.copyWith(
                    color: colorScheme.secondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  range.format(),
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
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
