import 'package:e_presensimobile/app/theme/app_colors.dart';
import 'package:e_presensimobile/app/router/app_page_route.dart';
import 'package:e_presensimobile/features/notifications/views/notifications_page.dart';
import 'package:e_presensimobile/shared/widgets/app_page_header.dart';
import 'package:flutter/material.dart';

class DashboardHeader extends StatelessWidget {
  final String email;
  final String name;
  final String role;

  const DashboardHeader({
    super.key,
    required this.email,
    this.name = '',
    required this.role,
  });

  @override
  Widget build(BuildContext context) {
    return AppPageHeader(
      eyebrow: 'Selamat Datang,',
      title: name.isEmpty ? email : name,
      subtitle: role.toUpperCase(),
      toolbarHeight: 100,
      leading: const Padding(
        padding: EdgeInsets.only(left: 16),
        child: CircleAvatar(
          backgroundImage: AssetImage('assets/images/profile.jpg'),
        ),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: IconButton(
            onPressed: () {
              Navigator.of(context).push<void>(
                AppPageRoute<void>(builder: (_) => const NotificationsPage()),
              );
            },
            icon: const Icon(
              Icons.notifications_none_outlined,
              color: AppColors.whitePrimary,
            ),
            tooltip: 'Notifikasi',
          ),
        ),
      ],
    );
  }
}
