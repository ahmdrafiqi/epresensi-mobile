import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:e_presensimobile/features/dashboard/data/dashboard_summary_service.dart';
import 'package:e_presensimobile/features/dashboard/widgets/attendance_summary.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/employee_dashboard_header.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/employee_layout.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/employee_time_format.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/today_attendance_card.dart';
import 'package:e_presensimobile/features/dashboard/widgets/quick_access_section.dart';
import 'package:e_presensimobile/features/dashboard/widgets/recent_activity_section.dart';
import 'package:e_presensimobile/features/history/data/history_service.dart';
import 'package:e_presensimobile/shared/models/user_model.dart';
import 'package:e_presensimobile/shared/widgets/staggered_entrance_list.dart';
import 'package:flutter/material.dart';

/// "Beranda" tab of the employee (pekerja) dashboard.
class EmployeeHomeView extends StatefulWidget {
  final UserModel user;
  final VoidCallback onOpenAttendance;
  final VoidCallback onOpenRequests;
  final VoidCallback onOpenHistory;

  /// Source of "Aktivitas Terbaru"; injectable for tests.
  final HistoryService? historyService;

  /// Source of "Ringkasan Kehadiran"; injectable for tests.
  final DashboardSummaryService? summaryService;

  /// Clock source; injectable for tests.
  final DateTime Function() now;

  const EmployeeHomeView({
    super.key,
    required this.user,
    required this.onOpenAttendance,
    required this.onOpenRequests,
    required this.onOpenHistory,
    this.historyService,
    this.summaryService,
    this.now = DateTime.now,
  });

  /// Max content width on tablets / landscape.
  static const double maxContentWidth = EmployeeLayout.maxContentWidth;

  @override
  State<EmployeeHomeView> createState() => _EmployeeHomeViewState();
}

class _EmployeeHomeViewState extends State<EmployeeHomeView> {
  /// Scroll distance after which the compact name appears in the app bar.
  static const _compactTitleOffset = 56.0;

  final _scrollController = ScrollController();
  final _showCompactTitle = ValueNotifier<bool>(false);

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    _showCompactTitle.value =
        _scrollController.hasClients &&
        _scrollController.offset > _compactTitleOffset;
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _showCompactTitle.dispose();
    super.dispose();
  }

  Widget _constrained(BuildContext context, Widget child) {
    final gutter = EmployeeLayout.gutter(context);

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: EmployeeHomeView.maxContentWidth,
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: gutter),
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;

    return CustomScrollView(
      controller: _scrollController,
      slivers: [
        EmployeeDashboardAppBar(
          compactTitle: EmployeeProfileHero.displayName(user),
          photoUrl: user.profilePhoto,
          showCompactTitle: _showCompactTitle,
        ),
        SliverToBoxAdapter(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: EmployeeHomeView.maxContentWidth,
              ),
              child: EmployeeProfileHero(
                user: user,
                greeting: EmployeeTimeFormat.greeting(widget.now()),
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: StaggeredEntranceList(
            children: [
              _constrained(
                context,
                TodayAttendanceCard(
                  nopek: widget.user.nopek,
                  onOpenAttendance: widget.onOpenAttendance,
                  now: widget.now,
                ),
              ),
              _constrained(
                context,
                AttendanceSummary(service: widget.summaryService),
              ),
              _constrained(
                context,
                QuickAccessSection(
                  onNavigateToAttendance: widget.onOpenAttendance,
                  onNavigateToRequests: widget.onOpenRequests,
                  onNavigateToHistory: widget.onOpenHistory,
                ),
              ),
              _constrained(
                context,
                RecentActivitySection(
                  onSeeAllTap: widget.onOpenHistory,
                  service: widget.historyService,
                  now: widget.now,
                ),
              ),
            ],
          ),
        ),
        // Clears the floating navigation bar.
        SliverToBoxAdapter(
          child: SizedBox(
            height: AppSpacing.section + MediaQuery.paddingOf(context).bottom,
          ),
        ),
      ],
    );
  }
}
