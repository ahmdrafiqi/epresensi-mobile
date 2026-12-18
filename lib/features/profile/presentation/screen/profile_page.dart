import 'dart:async';

import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:e_presensimobile/app/theme/app_theme.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/employee_layout.dart';
import 'package:e_presensimobile/features/notifications/widgets/notification_header_button.dart';
import 'package:e_presensimobile/features/profile/widgets/profile_identity_card.dart';
import 'package:e_presensimobile/features/profile/widgets/profile_info_section.dart';
import 'package:e_presensimobile/shared/models/user_model.dart';
import 'package:e_presensimobile/shared/widgets/adaptive_dialog.dart';
import 'package:e_presensimobile/shared/widgets/app_page_header.dart';
import 'package:e_presensimobile/shared/widgets/button_loading_indicator.dart';
import 'package:e_presensimobile/shared/widgets/staggered_entrance_list.dart';
import 'package:flutter/material.dart';

/// Profil tab, shared by the pekerja, manager and pengawas dashboards.
///
/// Read-only account data from the session plus logout. Features without a
/// backend (photo upload, password, login history, help, privacy, about)
/// are not shown; see `design-system/e-presensi/pages/profil.md`.
class ProfilePage extends StatefulWidget {
  final UserModel user;

  /// The dashboard's logout. Awaited so the button stays busy until it
  /// finishes; a failure is reported by the dashboard (or here, if it
  /// throws) and the button is enabled again.
  final FutureOr<void> Function() onLogout;

  const ProfilePage({super.key, required this.user, required this.onLogout});

  static const _roleLabels = {
    'pekerja': 'Pekerja',
    'manager': 'Manager',
    'pengawas': 'Pengawas',
  };

  /// Display label for a role ("pengawas" → "Pengawas").
  static String roleLabel(String role) {
    final normalized = role.trim().toLowerCase();
    if (normalized.isEmpty) return 'Pengguna';
    return _roleLabels[normalized] ??
        normalized[0].toUpperCase() + normalized.substring(1);
  }

  static const logoutFailedMessage = 'Gagal keluar. Silakan coba lagi.';

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  /// True from the first tap until logout finishes: blocks a second dialog
  /// and a second logout.
  bool _isBusy = false;
  bool _isLoggingOut = false;

  Future<void> _confirmLogout() async {
    if (_isBusy) return;
    setState(() => _isBusy = true);

    final confirmed = await showAppConfirmDialog(
      context,
      title: 'Keluar dari akun?',
      message: 'Anda perlu masuk kembali untuk menggunakan aplikasi.',
      confirmLabel: 'Keluar',
      destructive: true,
    );
    if (!mounted) return;
    if (!confirmed) {
      setState(() => _isBusy = false);
      return;
    }

    setState(() => _isLoggingOut = true);
    try {
      await widget.onLogout();
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(ProfilePage.logoutFailedMessage)),
        );
      }
    }
    // On success the dashboard has navigated away and this page is gone.
    if (mounted) {
      setState(() {
        _isBusy = false;
        _isLoggingOut = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final name = user.name.trim().isEmpty ? user.email : user.name.trim();
    final gutter = EmployeeLayout.gutter(context);

    return CustomScrollView(
      slivers: [
        const AppPageHeader(
          key: ValueKey('profile-header'),
          title: 'Profil',
          actions: [
            Padding(
              padding: EdgeInsetsDirectional.only(end: AppSpacing.lg),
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
                  AppSpacing.sm,
                  gutter,
                  // Clears the floating navigation bar.
                  AppSpacing.xxl + MediaQuery.paddingOf(context).bottom,
                ),
                child: StaggeredEntranceList(
                  spacingAfter: const [AppSpacing.section, AppSpacing.section],
                  children: [
                    ProfileIdentityCard(
                      name: name,
                      role: ProfilePage.roleLabel(user.role),
                      photoUrl: user.profilePhoto,
                    ),
                    ProfileInfoSection(
                      items: [
                        ProfileInfoItem('Email', user.email),
                        ProfileInfoItem('Nomor HP', user.phoneNumber),
                        ProfileInfoItem('NOPEK', user.nopek),
                        ProfileInfoItem('Jabatan', user.position),
                      ],
                    ),
                    _LogoutButton(
                      isLoggingOut: _isLoggingOut,
                      onPressed: _isBusy ? null : _confirmLogout,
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
}

/// Same look as the other primary buttons ("Absen Masuk", "Kirim
/// pengajuan"): themed FilledButton, full width, at least 52 dp, wraps.
class _LogoutButton extends StatelessWidget {
  static const buttonKey = ValueKey('profile-logout-button');

  final bool isLoggingOut;
  final VoidCallback? onPressed;

  const _LogoutButton({required this.isLoggingOut, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final text = Text(
      isLoggingOut ? 'Sedang keluar…' : 'Keluar',
      textAlign: TextAlign.center,
    );

    return ConstrainedBox(
      constraints: const BoxConstraints(
        minWidth: double.infinity,
        minHeight: AppSizes.buttonHeightLarge,
      ),
      child: FilledButton(
        key: buttonKey,
        onPressed: onPressed,
        style: isLoggingOut ? AppTheme.loadingButtonStyle : null,
        child: isLoggingOut
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox.square(
                    dimension: AppSizes.iconMd,
                    child: ButtonLoadingIndicator(),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Flexible(child: text),
                ],
              )
            : text,
      ),
    );
  }
}
