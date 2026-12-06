import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:e_presensimobile/features/dashboard/widgets/attendance_summary.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/employee_dashboard_header.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/employee_layout.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/employee_time_format.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/today_attendance_card.dart';
import 'package:e_presensimobile/features/dashboard/widgets/quick_access_section.dart';
import 'package:e_presensimobile/features/dashboard/widgets/recent_activity_section.dart';
import 'package:e_presensimobile/shared/models/user_model.dart';
import 'package:e_presensimobile/shared/widgets/staggered_entrance_list.dart';
import 'package:flutter/material.dart';

/// "Beranda" tab of the employee (pekerja) dashboard.
class EmployeeHomeView extends StatefulWidget {
  final UserModel user;
  final VoidCallback onOpenAttendance;
  final VoidCallback onOpenRequests;
  final VoidCallback onOpenHistory;

  /// Clock source; injectable for tests.
  final DateTime Function() now;

  const EmployeeHomeView({
    super.key,
    required this.user,
    required this.onOpenAttendance,
    required this.onOpenRequests,
    required this.onOpenHistory,
    this.now = DateTime.now,
  });

  /// Max content width on tablets / landscape.
  static const double maxContentWidth = EmployeeLayout.maxContentWidth;

  /// Red band under the header, behind the today card. Not animated.
  static const headerBandKey = ValueKey('employee-header-band');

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
    final colorScheme = Theme.of(context).colorScheme;
    final user = widget.user;

    return CustomScrollView(
      controller: _scrollController,
      slivers: [
        EmployeeDashboardAppBar(
          compactTitle: EmployeeProfileHero.displayName(user),
          showCompactTitle: _showCompactTitle,
        ),
        SliverToBoxAdapter(
          child: ColoredBox(
            color: colorScheme.primary,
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
        ),
        SliverToBoxAdapter(
          child: Stack(
            children: [
              // Red band behind the today card. It stays still: only the
              // cards animate in, so no white gap opens under the header.
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: AppSpacing.massive,
                child: DecoratedBox(
                  key: EmployeeHomeView.headerBandKey,
                  decoration: BoxDecoration(
                    color: colorScheme.primary,
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(AppRadius.xl),
                    ),
                  ),
                ),
              ),
              StaggeredEntranceList(
                children: [
                  _constrained(
                    context,
                    TodayAttendanceCard(
                      onOpenAttendance: widget.onOpenAttendance,
                      now: widget.now,
                    ),
                  ),
                  _constrained(context, const AttendanceSummary()),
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
                      activities: const [],
                      onSeeAllTap: widget.onOpenHistory,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.section)),
      ],
    );
  }
}
