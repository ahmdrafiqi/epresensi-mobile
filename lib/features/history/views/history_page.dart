import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:e_presensimobile/features/auth/presentation/sign_in_again.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/employee_layout.dart';
import 'package:e_presensimobile/features/history/data/history_service.dart';
import 'package:e_presensimobile/features/history/models/attendance_history.dart';
import 'package:e_presensimobile/features/history/models/history_period.dart';
import 'package:e_presensimobile/features/history/widgets/history_day_card.dart';
import 'package:e_presensimobile/features/history/widgets/history_list_section.dart';
import 'package:e_presensimobile/features/history/widgets/history_period_selector.dart';
import 'package:e_presensimobile/features/history/widgets/history_summary_section.dart';
import 'package:e_presensimobile/features/notifications/widgets/notification_header_button.dart';
import 'package:e_presensimobile/shared/data/api_client.dart';
import 'package:e_presensimobile/shared/widgets/app_page_header.dart';
import 'package:e_presensimobile/shared/widgets/staggered_entrance_list.dart';
import 'package:flutter/material.dart';

/// Riwayat tab, shared by the pekerja, manager and pengawas dashboards.
class HistoryPage extends StatefulWidget {
  final HistoryService? service;

  /// Device clock used for the period range; injectable for tests.
  final DateTime Function() now;

  const HistoryPage({super.key, this.service, this.now = DateTime.now});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  late final HistoryService _service = widget.service ?? ApiHistoryService();

  HistoryPeriod _selectedPeriod = HistoryPeriod.week;
  late HistoryDateRange _range = _selectedPeriod.rangeFor(widget.now());

  /// Of [_range]. Both null while loading.
  AttendanceHistory? _history;
  ApiException? _error;

  /// Latest request; older answers are ignored.
  int _request = 0;

  bool _isInitialized = false;
  int? _activationToken;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final token = StaggeredTabActivationScope.maybeOf(context);
    // Also when the tab is opened again: there may be new attendance.
    if (!_isInitialized || token != _activationToken) _load();
    _isInitialized = true;
    _activationToken = token;
  }

  /// Values of the same period stay visible while they are loaded again.
  Future<void> _load() async {
    final request = ++_request;
    final range = _selectedPeriod.rangeFor(widget.now());
    setState(() {
      if (range != _range) _history = null;
      _range = range;
      _error = null;
    });
    AttendanceHistory? history;
    ApiException? error;
    try {
      history = await _service.getHistory(range);
    } on ApiException catch (failure) {
      error = failure;
    }
    if (!mounted || request != _request) return;
    setState(() {
      _history = history;
      _error = error;
    });
  }

  void _selectPeriod(HistoryPeriod period) {
    if (period == _selectedPeriod) return;
    _selectedPeriod = period;
    _load();
  }

  Widget _constrained(Widget child, {double top = 0}) {
    final gutter = EmployeeLayout.gutter(context);
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: EmployeeLayout.maxContentWidth,
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(gutter, top, gutter, 0),
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    final signedOut = error?.kind == ApiErrorKind.signedOut;
    final days = _history?.days ?? const <HistoryDay>[];

    return RefreshIndicator(
      onRefresh: _load,
      edgeOffset: MediaQuery.paddingOf(context).top + kToolbarHeight,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          const AppPageHeader(
            title: 'Riwayat',
            actions: [
              Padding(
                padding: EdgeInsetsDirectional.only(end: AppSpacing.lg),
                child: NotificationHeaderButton(),
              ),
            ],
          ),
          SliverToBoxAdapter(
            child: _constrained(
              top: AppSpacing.sm,
              StaggeredEntranceList(
                children: [
                  _buildPeriod(context),
                  HistorySummarySection(
                    summary: _history?.summary,
                    hasError: error != null,
                  ),
                  HistoryListSection(
                    days: _history?.days,
                    errorMessage: error?.message,
                    retryLabel: signedOut ? 'Login ulang' : 'Coba lagi',
                    onRetry: signedOut ? () => signInAgain(context) : _load,
                  ),
                ],
              ),
            ),
          ),
          SliverList.builder(
            itemCount: days.length,
            itemBuilder: (context, index) => _constrained(
              top: index == 0 ? 0 : AppSpacing.md,
              HistoryDayCard(day: days[index]),
            ),
          ),
          // Clears the floating navigation bar.
          SliverToBoxAdapter(
            child: SizedBox(
              height: AppSpacing.xxl + MediaQuery.paddingOf(context).bottom,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPeriod(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HistoryPeriodSelector(
          selected: _selectedPeriod,
          onChanged: _selectPeriod,
        ),
        const SizedBox(height: AppSpacing.md),
        // Announced when the period changes.
        Semantics(
          container: true,
          liveRegion: true,
          label: '${_selectedPeriod.currentLabel}, ${_range.formatSpoken()}',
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
                  _range.format(),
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
