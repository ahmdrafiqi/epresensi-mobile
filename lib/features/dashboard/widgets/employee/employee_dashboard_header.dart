import 'package:e_presensimobile/app/router/app_page_route.dart';
import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:e_presensimobile/features/notifications/views/notifications_page.dart';
import 'package:e_presensimobile/shared/models/user_model.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Pinned red app bar of the employee dashboard.
///
/// Holds the notification action and fades in a compact name once the
/// profile hero has scrolled under it ([showCompactTitle]).
class EmployeeDashboardAppBar extends StatelessWidget {
  final String compactTitle;
  final ValueListenable<bool> showCompactTitle;

  const EmployeeDashboardAppBar({
    super.key,
    required this.compactTitle,
    required this.showCompactTitle,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return SliverAppBar(
      pinned: true,
      automaticallyImplyLeading: false,
      backgroundColor: colorScheme.primary,
      foregroundColor: colorScheme.onPrimary,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleSpacing: AppSpacing.screenHorizontal,
      systemOverlayStyle: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      title: ValueListenableBuilder<bool>(
        valueListenable: showCompactTitle,
        builder: (context, visible, child) => AnimatedOpacity(
          opacity: visible ? 1 : 0,
          duration: reduceMotion ? Duration.zero : AppDurations.fast,
          child: ExcludeSemantics(excluding: !visible, child: child),
        ),
        child: Text(
          compactTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textTheme.titleMedium?.copyWith(color: colorScheme.onPrimary),
        ),
      ),
      actions: [
        IconButton(
          tooltip: 'Notifikasi',
          color: colorScheme.onPrimary,
          icon: const Icon(Icons.notifications_none_rounded),
          onPressed: () => Navigator.of(context).push<void>(
            AppPageRoute<void>(builder: (_) => const NotificationsPage()),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
      ],
    );
  }
}

/// Greeting, name and job details of the signed-in employee, on the red
/// header background.
class EmployeeProfileHero extends StatelessWidget {
  final UserModel user;
  final String greeting;

  /// Shown instead of job details when the user has no position or NOPEK.
  final String roleLabel;

  const EmployeeProfileHero({
    super.key,
    required this.user,
    required this.greeting,
    this.roleLabel = 'Pekerja',
  });

  static String displayName(UserModel user) {
    final name = user.name.trim();
    return name.isEmpty ? user.email : name;
  }

  static String jobDetails(UserModel user, {String roleLabel = 'Pekerja'}) {
    final parts = [
      if (user.position != null) user.position!,
      if (user.nopek != null) 'NOPEK ${user.nopek}',
    ];
    return parts.isEmpty ? roleLabel : parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final onHeader = colorScheme.onPrimary;
    final name = displayName(user);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal,
        AppSpacing.xs,
        AppSpacing.screenHorizontal,
        AppSpacing.xl,
      ),
      child: MergeSemantics(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _EmployeeAvatar(name: name, photoUrl: user.profilePhoto),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    greeting,
                    style: textTheme.bodyMedium?.copyWith(color: onHeader),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    name,
                    style: textTheme.titleLarge?.copyWith(color: onHeader),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    jobDetails(user, roleLabel: roleLabel),
                    style: textTheme.bodyMedium?.copyWith(color: onHeader),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmployeeAvatar extends StatelessWidget {
  final String name;
  final String? photoUrl;

  const _EmployeeAvatar({required this.name, this.photoUrl});

  static String initials(String name) {
    final words = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();
    if (words.isEmpty) return '?';
    final letters = words.take(2).map((word) => word.characters.first);
    return letters.join().toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final url = photoUrl;
    final uri = url == null ? null : Uri.tryParse(url);
    final hasNetworkPhoto =
        uri != null && (uri.scheme == 'https' || uri.scheme == 'http');

    return ExcludeSemantics(
      child: CircleAvatar(
        radius: AppSizes.avatarLg / 2 - 8,
        backgroundColor: colorScheme.surface,
        foregroundImage: hasNetworkPhoto ? NetworkImage(url!) : null,
        onForegroundImageError: hasNetworkPhoto ? (_, _) {} : null,
        // Decorative initials must stay inside the fixed-size circle.
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.2,
          child: Text(
            initials(name),
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(color: colorScheme.primary),
          ),
        ),
      ),
    );
  }
}
