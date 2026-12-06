import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Whether the current theme platform should use Cupertino interaction
/// patterns (iOS and macOS).
bool isCupertinoPlatform(BuildContext context) {
  final platform = Theme.of(context).platform;
  return platform == TargetPlatform.iOS || platform == TargetPlatform.macOS;
}

/// Shows a confirmation dialog that is native on each platform:
/// a Cupertino alert on iOS, a Material 3 dialog on Android.
///
/// Returns `true` when the user confirms, `false` when they cancel or dismiss.
/// Use [destructive] for reject/delete/logout so the confirm action is shown
/// in the platform's destructive style.
Future<bool> showAppConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Ya',
  String cancelLabel = 'Batal',
  bool destructive = false,
}) async {
  final cupertino = isCupertinoPlatform(context);

  final result = await showAdaptiveDialog<bool>(
    context: context,
    barrierDismissible: !cupertino,
    builder: (dialogContext) {
      void close(bool value) => Navigator.of(dialogContext).pop(value);

      final List<Widget> actions;
      if (cupertino) {
        actions = [
          CupertinoDialogAction(
            onPressed: () => close(false),
            child: Text(cancelLabel),
          ),
          CupertinoDialogAction(
            isDefaultAction: !destructive,
            isDestructiveAction: destructive,
            onPressed: () => close(true),
            child: Text(confirmLabel),
          ),
        ];
      } else {
        final scheme = Theme.of(dialogContext).colorScheme;
        actions = [
          TextButton(
            onPressed: () => close(false),
            style: TextButton.styleFrom(
              foregroundColor: scheme.onSurfaceVariant,
            ),
            child: Text(cancelLabel),
          ),
          FilledButton(
            onPressed: () => close(true),
            style: destructive
                ? FilledButton.styleFrom(
                    backgroundColor: scheme.error,
                    foregroundColor: scheme.onError,
                  )
                : null,
            child: Text(confirmLabel),
          ),
        ];
      }

      return AlertDialog.adaptive(
        title: Text(title),
        content: Text(message),
        actions: actions,
      );
    },
  );

  return result ?? false;
}
