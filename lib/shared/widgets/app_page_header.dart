import 'package:e_presensimobile/app/theme/app_colors.dart';
import 'package:e_presensimobile/shared/widgets/app_backdrop.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AppPageHeader extends StatelessWidget {
  final String title;
  final String? eyebrow;
  final String? subtitle;
  final Widget? leading;
  final double? leadingWidth;
  final List<Widget> actions;
  final double toolbarHeight;
  final bool centerTitle;

  const AppPageHeader({
    super.key,
    required this.title,
    this.eyebrow,
    this.subtitle,
    this.leading,
    this.leadingWidth,
    this.actions = const [],
    this.toolbarHeight = 64,
    this.centerTitle = false,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return SliverAppBar(
      pinned: true,
      automaticallyImplyLeading: false,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: AppColors.transparent,
      backgroundColor: AppColors.transparent,
      foregroundColor: AppColors.ink,
      flexibleSpace: const AppBackdropBar(),
      systemOverlayStyle: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: AppColors.transparent,
      ),
      centerTitle: centerTitle,
      toolbarHeight: toolbarHeight,
      leading: leading,
      leadingWidth: leading == null ? null : leadingWidth ?? 64,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (eyebrow != null)
            Text(
              eyebrow!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
            ),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.headlineMedium?.copyWith(
              color: AppColors.ink,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (subtitle != null)
            Text(
              subtitle!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
            ),
        ],
      ),
      actions: actions,
    );
  }
}
