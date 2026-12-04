import 'package:e_presensimobile/app/theme/app_colors.dart';
import 'package:e_presensimobile/features/notifications/widgets/notification_header_button.dart';
import 'package:e_presensimobile/shared/models/user_model.dart';
import 'package:e_presensimobile/shared/widgets/app_page_header.dart';
import 'package:e_presensimobile/shared/widgets/staggered_entrance_list.dart';
import 'package:flutter/material.dart';

class ProfilePage extends StatelessWidget {
  final UserModel user;
  final VoidCallback onLogout;

  const ProfilePage({super.key, required this.user, required this.onLogout});

  String get _displayName =>
      user.name.trim().isEmpty ? 'Pengguna' : user.name.trim();

  String get _displayRole {
    final normalizedRole = user.role.trim().toLowerCase();
    if (normalizedRole.isEmpty) return 'Pengguna';
    return normalizedRole[0].toUpperCase() + normalizedRole.substring(1);
  }

  void _showUnavailableMessage(BuildContext context, String feature) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(feature),
        content: Text('$feature belum tersedia di aplikasi.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            ),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        AppPageHeader(
          key: const ValueKey('profile-header'),
          title: 'Profile',
          centerTitle: true,
          actions: const [
            Padding(
              padding: EdgeInsets.only(right: 16),
              child: NotificationHeaderButton(),
            ),
          ],
        ),
        SliverToBoxAdapter(
          child: SafeArea(
            top: false,
            child: StaggeredEntranceList(
              spacingAfter: const [24, 24, 8, 12, 24, 32],
              children: [
                _ProfileIdentity(
                  name: _displayName,
                  role: _displayRole,
                  profilePhoto: user.profilePhoto,
                  onEditPhoto: () =>
                      _showUnavailableMessage(context, 'Ubah foto profil'),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _ProfileDetails(user: user, role: _displayRole),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    'AKUN & APLIKASI',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _ProfileActionGroup(
                    children: [
                      _ProfileActionTile(
                        icon: Icons.lock_reset_outlined,
                        label: 'Ubah Password',
                        onTap: () =>
                            _showUnavailableMessage(context, 'Ubah Password'),
                      ),
                      const _ProfileMenuDivider(),
                      _ProfileActionTile(
                        icon: Icons.history,
                        label: 'Riwayat Login',
                        onTap: () =>
                            _showUnavailableMessage(context, 'Riwayat Login'),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _ProfileActionGroup(
                    children: [
                      _ProfileActionTile(
                        icon: Icons.support_agent_outlined,
                        label: 'Pusat Bantuan',
                        onTap: () =>
                            _showUnavailableMessage(context, 'Pusat Bantuan'),
                      ),
                      const _ProfileMenuDivider(),
                      _ProfileActionTile(
                        icon: Icons.info_outline,
                        label: 'Tentang Aplikasi',
                        onTap: () => _showUnavailableMessage(
                          context,
                          'Tentang Aplikasi',
                        ),
                      ),
                      const _ProfileMenuDivider(),
                      _ProfileActionTile(
                        icon: Icons.policy_outlined,
                        label: 'Kebijakan Privasi',
                        onTap: () => _showUnavailableMessage(
                          context,
                          'Kebijakan Privasi',
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: FilledButton.icon(
                    onPressed: onLogout,
                    icon: const Icon(Icons.logout_rounded, size: 20),
                    label: const Text('Keluar'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primaryRed.withValues(
                        alpha: 0.1,
                      ),
                      foregroundColor: AppColors.primaryRed,
                      minimumSize: const Size.fromHeight(48),
                      elevation: 0,
                      shadowColor: AppColors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      textStyle: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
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

class _ProfileIdentity extends StatelessWidget {
  final String name;
  final String role;
  final String? profilePhoto;
  final VoidCallback onEditPhoto;

  const _ProfileIdentity({
    required this.name,
    required this.role,
    required this.profilePhoto,
    required this.onEditPhoto,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: double.infinity,
              height: 80,
              key: const ValueKey('profile-identity-backdrop'),
              decoration: const BoxDecoration(
                color: AppColors.primaryRed,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(24),
                  bottomRight: Radius.circular(24),
                ),
              ),
            ),
            Positioned(
              top: 32,
              left: 0,
              right: 0,
              child: Center(
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppColors.whitePrimary,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.black.withValues(alpha: 0.12),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ClipOval(
                        child: profilePhoto == null
                            ? Image.asset(
                                'assets/images/profile.jpg',
                                width: 108,
                                height: 108,
                                fit: BoxFit.cover,
                              )
                            : Image.network(
                                profilePhoto!,
                                width: 108,
                                height: 108,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) =>
                                    Image.asset(
                                      'assets/images/profile.jpg',
                                      width: 108,
                                      height: 108,
                                      fit: BoxFit.cover,
                                    ),
                              ),
                      ),
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: const BoxDecoration(
                          color: AppColors.whitePrimary,
                          shape: BoxShape.circle,
                        ),
                        child: Material(
                          color: AppColors.primaryRed,
                          shape: const CircleBorder(),
                          child: IconButton(
                            onPressed: onEditPhoto,
                            tooltip: 'Ubah foto profil',
                            constraints: const BoxConstraints.tightFor(
                              width: 44,
                              height: 44,
                            ),
                            padding: const EdgeInsets.all(12),
                            icon: const Icon(
                              Icons.edit_outlined,
                              color: AppColors.whitePrimary,
                              size: 20,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 68),
        Text(
          name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            color: AppColors.primaryNavy,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.primaryRed.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            role,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: AppColors.primaryRed,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _ProfileDetails extends StatelessWidget {
  final UserModel user;
  final String role;

  const _ProfileDetails({required this.user, required this.role});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.whitePrimary,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          _ProfileDetailRow(
            icon: Icons.mail_outline,
            label: 'Email',
            value: user.email,
          ),
          const _ProfileDetailDivider(),
          _ProfileDetailRow(
            icon: Icons.phone_android_outlined,
            label: 'Nomor HP',
            value: user.phoneNumber ?? 'Belum tersedia',
          ),
          const _ProfileDetailDivider(),
          _ProfileDetailRow(
            icon: Icons.badge_outlined,
            label: 'Nopek',
            value: user.nopek ?? 'Belum tersedia',
          ),
          const _ProfileDetailDivider(),
          _ProfileDetailRow(
            icon: Icons.work_outline,
            label: 'Jabatan',
            value: user.position ?? 'Belum tersedia',
          ),
          const _ProfileDetailDivider(),
          _ProfileDetailRow(
            icon: Icons.admin_panel_settings_outlined,
            label: 'Peran Akun',
            value: role,
          ),
        ],
      ),
    );
  }
}

class _ProfileDetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _ProfileDetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final isUnavailable = value == 'Belum tersedia';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: AppColors.primaryRed, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppColors.textSecondary, fontSize: 11),
                ),
                const SizedBox(height: 8),
                Text(
                  value,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: isUnavailable
                        ? AppColors.textSecondary
                        : AppColors.primaryNavy,
                    fontStyle: isUnavailable ? FontStyle.italic : null,
                    fontWeight: isUnavailable
                        ? FontWeight.w400
                        : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileDetailDivider extends StatelessWidget {
  const _ProfileDetailDivider();

  @override
  Widget build(BuildContext context) {
    return const Divider(
      height: 24,
      thickness: 1,
      indent: 52,
      color: AppColors.background,
    );
  }
}

class _ProfileActionGroup extends StatelessWidget {
  final List<Widget> children;

  const _ProfileActionGroup({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.whitePrimary,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Material(
          color: AppColors.whitePrimary,
          child: Column(children: children),
        ),
      ),
    );
  }
}

class _ProfileMenuDivider extends StatelessWidget {
  const _ProfileMenuDivider();

  @override
  Widget build(BuildContext context) {
    return const Divider(
      height: 1,
      thickness: 1,
      indent: 68,
      endIndent: 16,
      color: AppColors.background,
    );
  }
}

class _ProfileActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ProfileActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      minLeadingWidth: 40,
      horizontalTitleGap: 12,
      minVerticalPadding: 14,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: AppColors.textSecondary, size: 22),
      ),
      title: Text(
        label,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: AppColors.primaryNavy,
          fontWeight: FontWeight.w500,
        ),
      ),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        color: AppColors.textSecondary,
      ),
    );
  }
}
