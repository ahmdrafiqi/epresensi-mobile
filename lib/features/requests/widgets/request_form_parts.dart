import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:flutter/material.dart';

/// Visible field label shown above a control ("Alasan *"). It wraps at any
/// text size, unlike an in-border floating label.
///
/// When the control announces its own label, set [excludeFromSemantics] so
/// it is not read twice. Otherwise (e.g. Lampiran, whose button only says
/// "Pilih file") the label and helper are read before the control.
class RequestFieldLabel extends StatelessWidget {
  final String text;
  final bool required;
  final String? helper;
  final bool excludeFromSemantics;

  const RequestFieldLabel(
    this.text, {
    super.key,
    this.required = false,
    this.helper,
    this.excludeFromSemantics = true,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    final content = Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              text: text,
              children: [
                if (required)
                  TextSpan(
                    text: ' *',
                    style: TextStyle(color: colorScheme.error),
                  ),
              ],
            ),
            style: textTheme.labelLarge?.copyWith(color: colorScheme.secondary),
          ),
          if (helper != null) ...[
            const SizedBox(height: AppSpacing.xxs),
            Text(
              helper!,
              style: textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
    // One node ("Lampiran (opsional), PDF, JPG…") when read aloud.
    return excludeFromSemantics
        ? ExcludeSemantics(child: content)
        : MergeSemantics(child: content);
  }
}

/// Error line under a custom (non-text) control, matching the theme's
/// input error style. Announced as a live region when it appears.
class RequestFieldError extends StatelessWidget {
  final String message;

  const RequestFieldError(this.message, {super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsetsDirectional.only(
        start: AppSpacing.lg,
        top: AppSpacing.xs,
      ),
      // Its own node: inside a FormField, loose text would otherwise become
      // the field node's label and be read before the control.
      child: Semantics(
        container: true,
        liveRegion: true,
        child: Text(
          message,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: colorScheme.error),
        ),
      ),
    );
  }
}

/// Full-width button with a minimum (never fixed) height, so the label can
/// grow with the user's text size.
class RequestButtonBox extends StatelessWidget {
  final double minHeight;
  final Widget child;

  const RequestButtonBox({
    super.key,
    this.minHeight = AppSizes.buttonHeight,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        minWidth: double.infinity,
        minHeight: minHeight,
      ),
      child: child,
    );
  }
}
