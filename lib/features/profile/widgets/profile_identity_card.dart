import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:e_presensimobile/features/profile/widgets/profile_avatar.dart';
import 'package:flutter/material.dart';

/// Avatar, full name and role. Read as one node: "Budi Santoso, Pekerja".
/// The name wraps on as many lines as it needs.
class ProfileIdentityCard extends StatelessWidget {
  final String name;
  final String role;
  final String? photoUrl;

  const ProfileIdentityCard({
    super.key,
    required this.name,
    required this.role,
    this.photoUrl,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Semantics(
      container: true,
      label: '$name, $role',
      excludeSemantics: true,
      child: Card(
        child: Padding(
          padding: AppSpacing.card,
          child: Row(
            children: [
              ProfileAvatar(name: name, photoUrl: photoUrl),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: textTheme.titleLarge?.copyWith(
                        color: colorScheme.secondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      role,
                      style: textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
