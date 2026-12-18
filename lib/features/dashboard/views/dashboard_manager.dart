import 'package:e_presensimobile/app/router/app_page_route.dart';
import 'package:e_presensimobile/app/router/app_router.dart';
import 'package:e_presensimobile/features/approval/views/approval_page.dart';
import 'package:e_presensimobile/features/attendance/views/attendance_page.dart';
import 'package:e_presensimobile/features/auth/data/auth_service.dart';
import 'package:e_presensimobile/features/dashboard/widgets/dashboard_navigation_bar.dart';
import 'package:e_presensimobile/features/dashboard/widgets/lazy_dashboard_tab_stack.dart';
import 'package:e_presensimobile/features/dashboard/widgets/manager/manager_home_view.dart';
import 'package:e_presensimobile/features/history/views/history_page.dart';
import 'package:e_presensimobile/features/profile/presentation/screen/profile_page.dart';
import 'package:e_presensimobile/features/requests/views/submission_page.dart';
import 'package:e_presensimobile/shared/models/user_model.dart';
import 'package:e_presensimobile/shared/widgets/app_backdrop.dart';
import 'package:flutter/material.dart';

class DashboardManager extends StatefulWidget {
  final UserModel user;

  const DashboardManager({super.key, required this.user});

  @override
  State<DashboardManager> createState() => _DashboardManagerState();
}

class _DashboardManagerState extends State<DashboardManager> {
  static const _homeIndex = 0;

  int _selectedIndex = _homeIndex;
  bool _isLoggingOut = false;

  void _openApprovals() {
    Navigator.of(context).push(
      AppPageRoute<void>(
        builder: (_) => Scaffold(
          body: AppBackdrop(
            child: ApprovalPage(
              title: 'Persetujuan',
              nopek: widget.user.nopek,
              showBackButton: true,
            ),
          ),
        ),
      ),
    );
  }

  void _selectTab(int index) => setState(() => _selectedIndex = index);

  Future<void> _logout() async {
    if (_isLoggingOut) return;
    setState(() => _isLoggingOut = true);

    String? warning;
    try {
      warning = await AuthService().logout();
    } on AuthException catch (error) {
      if (!mounted) return;
      setState(() => _isLoggingOut = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
      return;
    }

    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pushNamedAndRemoveUntil(
      context,
      AppRoutes.login,
      (route) => false,
    );
    if (warning != null) {
      messenger.showSnackBar(SnackBar(content: Text(warning)));
    }
  }

  @override
  Widget build(BuildContext context) {
    // Android back: from another tab return to Beranda first (same as the
    // pekerja dashboard).
    return PopScope(
      canPop: _selectedIndex == _homeIndex,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _selectedIndex = _homeIndex);
      },
      child: Scaffold(
        // Content scrolls behind the floating navigation bar.
        extendBody: true,
        body: AppBackdrop(
          child: LazyDashboardTabStack(
            index: _selectedIndex,
            cacheKey: (
              widget.user.id,
              widget.user.name,
              widget.user.email,
              widget.user.role,
              widget.user.profilePhoto,
              widget.user.phoneNumber,
              widget.user.nopek,
              widget.user.position,
            ),
            pageBuilders: [
              (_) => ManagerHomeView(
                user: widget.user,
                onOpenAttendance: () => _selectTab(1),
                onOpenRequests: () => _selectTab(2),
                onOpenHistory: () => _selectTab(3),
                onOpenApprovals: _openApprovals,
              ),
              (_) => AttendancePage(nopek: widget.user.nopek),
              (_) => SubmissionPage(nopek: widget.user.nopek),
              (_) => const HistoryPage(),
              (_) => ProfilePage(user: widget.user, onLogout: _logout),
            ],
          ),
        ),
        bottomNavigationBar: DashboardNavigationBar(
          currentIndex: _selectedIndex,
          onTap: _selectTab,
          role: widget.user.role,
        ),
      ),
    );
  }
}
