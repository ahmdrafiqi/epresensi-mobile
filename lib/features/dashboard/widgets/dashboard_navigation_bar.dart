import 'package:e_presensimobile/app/theme/app_colors.dart';
import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:flutter/material.dart';

typedef _NavItem = ({
  int index,
  IconData icon,
  IconData selectedIcon,
  String label,
});

/// Floating navigation: a white pill with four tabs and a round gradient
/// button for Presensi (tab 1), the main task of the app.
///
/// Use with `Scaffold.extendBody`; the area around it stays see-through.
class DashboardNavigationBar extends StatelessWidget {
  static const double _height = 64;
  static const double _maxWidth = 480;
  static const _attendanceIndex = 1;
  static const _tabCount = 5;

  final int currentIndex;
  final ValueChanged<int> onTap;
  final String role;

  const DashboardNavigationBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.role,
  });

  /// The shown tab; an out-of-range [currentIndex] falls back to Beranda.
  int get selectedIndex =>
      currentIndex < 0 || currentIndex >= _tabCount ? 0 : currentIndex;

  static const _NavItem _requests = (
    index: 2,
    icon: Icons.assignment_outlined,
    selectedIcon: Icons.assignment,
    label: 'Pengajuan',
  );

  static const _NavItem _validation = (
    index: 2,
    icon: Icons.fact_check_outlined,
    selectedIcon: Icons.fact_check,
    label: 'Validasi',
  );

  List<_NavItem> get _items => [
    (
      index: 0,
      icon: Icons.home_outlined,
      selectedIcon: Icons.home,
      label: 'Beranda',
    ),
    role.trim().toLowerCase() == 'pengawas' ? _validation : _requests,
    (
      index: 3,
      icon: Icons.history,
      selectedIcon: Icons.history,
      label: 'Riwayat',
    ),
    (
      index: 4,
      icon: Icons.person_outline,
      selectedIcon: Icons.person,
      label: 'Profil',
    ),
  ];

  static const _shadow = [
    BoxShadow(color: AppColors.shadow, blurRadius: 24, offset: Offset(0, 8)),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          0,
        ),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _maxWidth),
            // Same cap as Material's NavigationBar: labels stay in the bar.
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.3,
              child: Semantics(
                container: true,
                explicitChildNodes: true,
                child: SizedBox(
                  height: _height,
                  child: Row(
                    children: [
                      Expanded(child: _buildPill()),
                      const SizedBox(width: AppSpacing.md),
                      _AttendanceButton(
                        size: _height,
                        selected: selectedIndex == _attendanceIndex,
                        onTap: () => onTap(_attendanceIndex),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPill() {
    const shape = StadiumBorder();
    return DecoratedBox(
      decoration: const ShapeDecoration(shape: shape, shadows: _shadow),
      child: Material(
        color: AppColors.card,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final item in _items)
                Expanded(
                  child: _NavTab(
                    item: item,
                    selected: selectedIndex == item.index,
                    onTap: () => onTap(item.index),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavTab extends StatelessWidget {
  final _NavItem item;
  final bool selected;
  final VoidCallback onTap;

  const _NavTab({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: _IconLabel(
          icon: selected ? item.selectedIcon : item.icon,
          label: item.label,
          color: selected ? AppColors.primary : AppColors.textMuted,
          emphasized: selected,
        ),
      ),
    );
  }
}

class _AttendanceButton extends StatelessWidget {
  final double size;
  final bool selected;
  final VoidCallback onTap;

  const _AttendanceButton({
    required this.size,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.primary, AppColors.accentTeal],
          ),
          // A white ring marks the open tab.
          border: selected ? Border.all(color: AppColors.card, width: 3) : null,
          boxShadow: DashboardNavigationBar._shadow,
        ),
        child: Material(
          type: MaterialType.transparency,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: Semantics(
            button: true,
            selected: selected,
            child: InkWell(
              onTap: onTap,
              child: _IconLabel(
                icon: Icons.login_rounded,
                label: 'Presensi',
                color: AppColors.card,
                emphasized: true,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _IconLabel extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final bool emphasized;

  const _IconLabel({
    required this.icon,
    required this.label,
    required this.color,
    required this.emphasized,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 22, color: color),
          const SizedBox(height: AppSpacing.xxs),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: color,
                letterSpacing: 0,
                fontWeight: emphasized ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
