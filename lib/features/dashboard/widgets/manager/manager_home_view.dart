import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:e_presensimobile/features/approval/widgets/approval_shortcut.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/employee_dashboard_header.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/employee_layout.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/employee_time_format.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/today_attendance_card.dart';
import 'package:e_presensimobile/features/dashboard/widgets/quick_access_section.dart';
import 'package:e_presensimobile/shared/models/user_model.dart';
import 'package:e_presensimobile/shared/widgets/staggered_entrance_list.dart';
import 'package:flutter/material.dart';

/// "Beranda" tab of the manager dashboard.
///
/// Same header, red band and today card as the employee home; then the
/// link to the team's requests and the quick actions. See
/// `design-system/e-presensi/pages/dashboard-manager.md`.
class ManagerHomeView extends StatefulWidget {
  final UserModel user;
  final VoidCallback onOpenAttendance;
  final VoidCallback onOpenRequests;
  final VoidCallback onOpenHistory;
  final VoidCallback onOpenApprovals;

  /// Clock source; injectable for tests.
  final DateTime Function() now;

  const ManagerHomeView({
    super.key,
    required this.user,
    required this.onOpenAttendance,
    required this.onOpenRequests,
    required this.onOpenHistory,
    required this.onOpenApprovals,
    this.now = DateTime.now,
  });

  static const roleLabel = 'Manager';

  @override
  State<ManagerHomeView> createState() => _ManagerHomeViewState();
}

class _ManagerHomeViewState extends State<ManagerHomeView> {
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
    _scrollController.removeListener(_onScroll);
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
          maxWidth: EmployeeLayout.maxContentWidth,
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
                maxWidth: EmployeeLayout.maxContentWidth,
              ),
              child: EmployeeProfileHero(
                user: user,
                greeting: EmployeeTimeFormat.greeting(widget.now()),
                roleLabel: ManagerHomeView.roleLabel,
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
                ApprovalShortcut(
                  title: 'Persetujuan tim',
                  buttonLabel: 'Buka persetujuan',
                  onOpen: widget.onOpenApprovals,
                ),
              ),
              _constrained(
                context,
                QuickAccessSection(
                  onNavigateToAttendance: widget.onOpenAttendance,
                  onNavigateToRequests: widget.onOpenRequests,
                  onNavigateToHistory: widget.onOpenHistory,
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
