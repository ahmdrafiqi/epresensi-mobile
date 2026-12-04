import 'package:e_presensimobile/app/theme/app_colors.dart';
import 'package:e_presensimobile/app/router/app_page_route.dart';
import 'package:e_presensimobile/features/notifications/views/notifications_page.dart';
import 'package:flutter/material.dart';

class NotificationHeaderButton extends StatelessWidget {
  const NotificationHeaderButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: () => Navigator.of(context).push<void>(
        AppPageRoute<void>(builder: (_) => const NotificationsPage()),
      ),
      tooltip: 'Notifikasi',
      padding: const EdgeInsets.all(12),
      icon: const Icon(
        Icons.notifications_none_outlined,
        color: AppColors.whitePrimary,
      ),
    );
  }
}
