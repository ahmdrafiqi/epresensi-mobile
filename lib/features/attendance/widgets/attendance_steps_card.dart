import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:e_presensimobile/app/theme/app_status_colors.dart';
import 'package:flutter/material.dart';

/// Section title used on the Presensi screen ("Langkah …", "Bukti presensi").
class AttendanceSectionHeader extends StatelessWidget {
  final String title;

  const AttendanceSectionHeader({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(
        top: AppSpacing.section,
        bottom: AppSpacing.md,
      ),
      child: Semantics(
        header: true,
        child: Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            color: theme.colorScheme.secondary,
          ),
        ),
      ),
    );
  }
}

enum AttendanceStepState { pending, inProgress, ready, done, failed }

/// One numbered step of the capture flow.
class AttendanceStep {
  final String title;
  final AttendanceStepState state;
  final String statusLabel;

  /// Secondary content under the status (details, messages, actions).
  final List<Widget> details;

  const AttendanceStep({
    required this.title,
    required this.state,
    required this.statusLabel,
    this.details = const [],
  });
}

/// "Langkah absen masuk/pulang": location → photo → confirmation, each with a
/// text status so progress is never conveyed by color alone.
class AttendanceStepsCard extends StatelessWidget {
  final List<AttendanceStep> steps;

  const AttendanceStepsCard({super.key, required this.steps});

  @override
  Widget build(BuildContext context) {
    // Not a semantics container: each step is its own node, read in order.
    return Card(
      semanticContainer: false,
      child: Padding(
        padding: AppSpacing.card,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var index = 0; index < steps.length; index++) ...[
              if (index > 0)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                  child: Divider(height: 1),
                ),
              _StepRow(number: index + 1, step: steps[index]),
            ],
          ],
        ),
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  final int number;
  final AttendanceStep step;

  const _StepRow({required this.number, required this.step});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final colorScheme = theme.colorScheme;
    final status = AppStatusColors.of(context);

    final statusColor = switch (step.state) {
      AttendanceStepState.done => status.success,
      AttendanceStepState.failed => colorScheme.error,
      AttendanceStepState.inProgress ||
      AttendanceStepState.ready => colorScheme.secondary,
      AttendanceStepState.pending => colorScheme.onSurfaceVariant,
    };

    // One node per step: "Langkah 1, Lokasi GPS, Selesai" followed by its
    // detail text. Buttons and messages inside keep their own nodes.
    return Semantics(
      container: true,
      liveRegion: true,
      label: 'Langkah $number, ${step.title}, ${step.statusLabel}',
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _StepMarker(number: number, state: step.state),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        step.title,
                        style: textTheme.titleSmall?.copyWith(
                          color: colorScheme.secondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        step.statusLabel,
                        style: textTheme.labelMedium?.copyWith(
                          color: statusColor,
                        ),
                      ),
                    ],
                  ),
                ),
                for (final detail in step.details) ...[
                  const SizedBox(height: AppSpacing.sm),
                  detail,
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StepMarker extends StatelessWidget {
  static const double _size = 28;

  final int number;
  final AttendanceStepState state;

  const _StepMarker({required this.number, required this.state});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final status = AppStatusColors.of(context);

    final (background, foreground) = switch (state) {
      AttendanceStepState.done => (
        status.successContainer,
        status.onSuccessContainer,
      ),
      AttendanceStepState.failed => (
        colorScheme.errorContainer,
        colorScheme.onErrorContainer,
      ),
      AttendanceStepState.ready || AttendanceStepState.inProgress => (
        colorScheme.secondaryContainer,
        colorScheme.secondary,
      ),
      AttendanceStepState.pending => (
        colorScheme.surfaceContainer,
        colorScheme.onSurfaceVariant,
      ),
    };

    final Widget content = switch (state) {
      AttendanceStepState.done => Icon(
        Icons.check_rounded,
        size: AppSizes.iconSm,
        color: foreground,
      ),
      AttendanceStepState.failed => Icon(
        Icons.priority_high_rounded,
        size: AppSizes.iconSm,
        color: foreground,
      ),
      _ => Text(
        '$number',
        style: theme.textTheme.labelMedium?.copyWith(color: foreground),
      ),
    };

    // Min size (not fixed) so the number can grow with the text scale.
    return ExcludeSemantics(
      child: Container(
        constraints: const BoxConstraints(minWidth: _size, minHeight: _size),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: content,
      ),
    );
  }
}

enum AttendanceMessageTone { info, error }

/// Inline message under a step: the single place an error is shown, with its
/// recovery actions directly below.
class AttendanceInlineMessage extends StatelessWidget {
  final String message;
  final AttendanceMessageTone tone;
  final List<Widget> actions;

  const AttendanceInlineMessage({
    super.key,
    required this.message,
    this.tone = AttendanceMessageTone.info,
    this.actions = const [],
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isError = tone == AttendanceMessageTone.error;
    final background = isError
        ? colorScheme.errorContainer
        : colorScheme.tertiaryContainer;
    final foreground = isError
        ? colorScheme.onErrorContainer
        : colorScheme.onTertiaryContainer;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          liveRegion: isError,
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: background,
              borderRadius: AppRadius.control,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  isError
                      ? Icons.error_outline_rounded
                      : Icons.info_outline_rounded,
                  size: AppSizes.iconMd,
                  color: isError ? colorScheme.error : foreground,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    message,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: foreground,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (actions.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Wrap(spacing: AppSpacing.sm, children: actions),
          ),
      ],
    );
  }
}
