import 'package:e_presensimobile/app/theme/app_colors.dart';
import 'package:e_presensimobile/features/notifications/widgets/notification_header_button.dart';
import 'package:e_presensimobile/shared/widgets/app_page_header.dart';
import 'package:e_presensimobile/shared/widgets/staggered_entrance_list.dart';
import 'package:flutter/material.dart';

class ApprovalPage extends StatelessWidget {
  const ApprovalPage({super.key});

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        const AppPageHeader(
          title: 'Approval',
          centerTitle: true,
          actions: [
            Padding(
              padding: EdgeInsets.only(right: 16),
              child: NotificationHeaderButton(),
            ),
          ],
        ),
        const SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: StaggeredEntranceList(
              children: [
                Text(
                  'Ini halaman Approval',
                  style: TextStyle(color: AppColors.primaryNavy, fontSize: 20),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
