import 'package:e_presensimobile/app/router/app_router.dart';
import 'package:e_presensimobile/features/approval/views/approval_page.dart';
import 'package:e_presensimobile/features/attendance/views/attendance_page.dart';
import 'package:e_presensimobile/features/auth/data/auth_service.dart';
import 'package:e_presensimobile/features/dashboard/widgets/dashboard_navigation_bar.dart';
import 'package:e_presensimobile/features/dashboard/widgets/lazy_dashboard_tab_stack.dart';
import 'package:e_presensimobile/features/dashboard/widgets/pengawas/pengawas_home_view.dart';
import 'package:e_presensimobile/features/history/views/history_page.dart';
import 'package:e_presensimobile/features/profile/presentation/screen/profile_page.dart';
import 'package:e_presensimobile/shared/models/user_model.dart';
import 'package:e_presensimobile/shared/widgets/app_backdrop.dart';
import 'package:flutter/material.dart';

class DashboardPengawas extends StatefulWidget {
  final UserModel user;

  const DashboardPengawas({super.key, required this.user});

  @override
  State<DashboardPengawas> createState() => _DashboardPengawasState();
}

class _DashboardPengawasState extends State<DashboardPengawas> {
  static const _homeIndex = 0;

  int _selectedIndex = _homeIndex;
  bool _isLoggingOut = false;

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
    // Android back: from another tab return to Beranda first; on Beranda the
    // route may pop (same as the pekerja and manager dashboards).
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
              (_) => PengawasHomeView(
                user: widget.user,
                onOpenAttendance: () => _selectTab(1),
                onOpenHistory: () => _selectTab(3),
                onOpenApprovals: () => _selectTab(2),
              ),
              (_) => AttendancePage(nopek: widget.user.nopek),
              (_) => ApprovalPage(nopek: widget.user.nopek),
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
