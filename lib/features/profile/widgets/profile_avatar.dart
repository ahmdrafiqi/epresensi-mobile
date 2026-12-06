import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:flutter/material.dart';

/// User photo from the server, falling back to initials when there is no
/// http(s) URL or the image fails to load. Same look as the approved
/// employee dashboard avatar. Decorative: the name is read next to it.
class ProfileAvatar extends StatelessWidget {
  static const double size = AppSizes.avatarLg;

  final String name;
  final String? photoUrl;

  const ProfileAvatar({super.key, required this.name, this.photoUrl});

  /// First letters of the first two words ("Budi Santoso" → "BS").
  static String initials(String name) {
    final words = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();
    if (words.isEmpty) return '?';
    return words
        .take(2)
        .map((word) => word.characters.first)
        .join()
        .toUpperCase();
  }

  /// The photo URL when it can be loaded over the network, else `null`.
  static Uri? networkPhoto(String? url) {
    if (url == null) return null;
    final uri = Uri.tryParse(url);
    if (uri == null || !uri.hasAuthority) return null;
    return uri.scheme == 'https' || uri.scheme == 'http' ? uri : null;
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final photo = networkPhoto(photoUrl);

    return ExcludeSemantics(
      child: CircleAvatar(
        radius: size / 2,
        backgroundColor: colorScheme.surfaceContainer,
        foregroundImage: photo == null ? null : NetworkImage(photo.toString()),
        // On a load error the initials underneath stay visible.
        onForegroundImageError: photo == null ? null : (_, _) {},
        // Initials must stay inside the fixed-size circle.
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
