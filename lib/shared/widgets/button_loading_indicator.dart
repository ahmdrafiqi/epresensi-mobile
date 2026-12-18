import 'package:e_presensimobile/shared/widgets/adaptive_dialog.dart';
import 'package:flutter/material.dart';

/// White progress indicator for a primary button that uses
/// `AppTheme.loadingButtonStyle` while it is busy. Native on each platform.
class ButtonLoadingIndicator extends StatelessWidget {
  const ButtonLoadingIndicator({super.key});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onPrimary;
    return CircularProgressIndicator.adaptive(
      strokeWidth: 2,
      valueColor: AlwaysStoppedAnimation(color),
      // iOS tints its activity indicator with `backgroundColor`; on Android
      // this would paint a visible track.
      backgroundColor: isCupertinoPlatform(context) ? color : null,
    );
  }
}
