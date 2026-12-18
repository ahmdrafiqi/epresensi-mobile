import 'package:e_presensimobile/app/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// Page background: a soft mint-to-sky wash at the top that fades into the
/// page color. Static (does not scroll).
class AppBackdrop extends StatelessWidget {
  static const double _washHeight = 320;

  final Widget child;

  const AppBackdrop({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.background,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const Align(
            alignment: Alignment.topCenter,
            child: _BackdropWash(height: _washHeight),
          ),
          child,
        ],
      ),
    );
  }
}

/// The top slice of [AppBackdrop], for pinned app bars: content scrolls away
/// under the bar while the bar still blends into the page.
class AppBackdropBar extends StatelessWidget {
  const AppBackdropBar({super.key});

  @override
  Widget build(BuildContext context) {
    return const ClipRect(
      child: OverflowBox(
        alignment: Alignment.topCenter,
        minHeight: AppBackdrop._washHeight,
        maxHeight: AppBackdrop._washHeight,
        child: _BackdropWash(height: AppBackdrop._washHeight),
      ),
    );
  }
}

class _BackdropWash extends StatelessWidget {
  final double height;

  const _BackdropWash({required this.height});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: height,
      child: const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.washMint, AppColors.washSky],
          ),
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AppColors.backgroundClear, AppColors.background],
            ),
          ),
        ),
      ),
    );
  }
}
