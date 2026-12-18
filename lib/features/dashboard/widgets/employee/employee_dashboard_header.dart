import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:e_presensimobile/features/notifications/widgets/notification_header_button.dart';
import 'package:e_presensimobile/shared/models/user_model.dart';
import 'package:e_presensimobile/shared/widgets/app_backdrop.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Pinned app bar of the dashboards.
///
/// Holds the avatar and the notification action, and fades in a compact name once the
/// profile hero has scrolled under it ([showCompactTitle]).
class EmployeeDashboardAppBar extends StatelessWidget {
  final String compactTitle;
  final String? photoUrl;
  final ValueListenable<bool> showCompactTitle;

  const EmployeeDashboardAppBar({
    super.key,
    required this.compactTitle,
    this.photoUrl,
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
      toolbarHeight: 64,
      backgroundColor: Colors.transparent,
      foregroundColor: colorScheme.onSurface,
      flexibleSpace: const AppBackdropBar(),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleSpacing: AppSpacing.screenHorizontal,
      systemOverlayStyle: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
      ),
      title: Row(
        children: [
          _EmployeeAvatar(name: compactTitle, photoUrl: photoUrl),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: ValueListenableBuilder<bool>(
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
                style: textTheme.titleMedium,
              ),
            ),
          ),
        ],
      ),
      actions: [
        const NotificationHeaderButton(),
        const SizedBox(width: AppSpacing.lg),
      ],
    );
  }
}

/// Job details, greeting and name of the signed-in employee.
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
    final name = displayName(user);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal,
        AppSpacing.xs,
        AppSpacing.screenHorizontal,
        AppSpacing.xl,
      ),
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              jobDetails(user, roleLabel: roleLabel),
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              greeting,
              style: textTheme.headlineLarge?.copyWith(
                color: colorScheme.onSurface,
              ),
            ),
            Text(
              name,
              style: textTheme.headlineLarge?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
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
        radius: 22,
        backgroundColor: colorScheme.primary,
        foregroundImage: hasNetworkPhoto ? NetworkImage(url!) : null,
        onForegroundImageError: hasNetworkPhoto ? (_, _) {} : null,
        // Decorative initials must stay inside the fixed-size circle.
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.2,
          child: Text(
            initials(name),
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(color: colorScheme.onPrimary),
          ),
        ),
      ),
    );
  }
}
