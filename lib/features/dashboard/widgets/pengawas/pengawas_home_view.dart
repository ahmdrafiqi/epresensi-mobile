import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:e_presensimobile/features/approval/widgets/approval_shortcut.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/employee_dashboard_header.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/employee_layout.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/employee_time_format.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/today_attendance_card.dart';
import 'package:e_presensimobile/features/dashboard/widgets/pengawas/pengawas_quick_access.dart';
import 'package:e_presensimobile/shared/models/user_model.dart';
import 'package:e_presensimobile/shared/widgets/staggered_entrance_list.dart';
import 'package:flutter/material.dart';

/// "Beranda" tab of the pengawas dashboard.
///
/// Same header, red band and today card as the employee and manager homes;
/// then the "Validasi tim" link and two quick actions. See
/// `design-system/e-presensi/pages/dashboard-pengawas.md`.
class PengawasHomeView extends StatefulWidget {
  final UserModel user;
  final VoidCallback onOpenAttendance;
  final VoidCallback onOpenHistory;
  final VoidCallback onOpenApprovals;

  /// Clock source; injectable for tests.
  final DateTime Function() now;

  const PengawasHomeView({
    super.key,
    required this.user,
    required this.onOpenAttendance,
    required this.onOpenHistory,
    required this.onOpenApprovals,
    this.now = DateTime.now,
  });

  static const roleLabel = 'Pengawas';

  @override
  State<PengawasHomeView> createState() => _PengawasHomeViewState();
}

class _PengawasHomeViewState extends State<PengawasHomeView> {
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
                roleLabel: PengawasHomeView.roleLabel,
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
                  title: 'Validasi tim',
                  buttonLabel: 'Buka validasi',
                  onOpen: widget.onOpenApprovals,
                ),
              ),
              _constrained(
                context,
                PengawasQuickAccess(
                  onNavigateToAttendance: widget.onOpenAttendance,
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
