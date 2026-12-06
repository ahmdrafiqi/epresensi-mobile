import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/dashboard_section_header.dart';
import 'package:flutter/material.dart';

/// One read-only account field. A `null` value is shown as "Belum tersedia".
class ProfileInfoItem {
  final String label;
  final String? value;

  const ProfileInfoItem(this.label, this.value);
}

/// "Informasi akun": label/value rows in one card, no icons. Each row is a
/// single screen-reader node ("Email, budi@…"), and values wrap fully.
class ProfileInfoSection extends StatelessWidget {
  static const unavailable = 'Belum tersedia';

  final List<ProfileInfoItem> items;

  const ProfileInfoSection({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const DashboardSectionHeader(title: 'Informasi akun'),
        Card(
          semanticContainer: false,
          child: Column(
            // Rows span the card so labels and values start at the edge.
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var index = 0; index < items.length; index++) ...[
                if (index > 0) const Divider(height: 1),
                _InfoRow(item: items[index]),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  final ProfileInfoItem item;

  const _InfoRow({required this.item});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final value = item.value;
    final isAvailable = value != null;

    return Semantics(
      container: true,
      label:
          '${item.label}, ${isAvailable ? value : ProfileInfoSection.unavailable.toLowerCase()}',
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: AppSizes.listTileMinHeight,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.label,
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                value ?? ProfileInfoSection.unavailable,
                style: textTheme.bodyLarge?.copyWith(
                  color: isAvailable
                      ? colorScheme.secondary
                      : colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
