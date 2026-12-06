import 'dart:io';

import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:e_presensimobile/features/attendance/models/attendance_capture.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/employee_time_format.dart';
import 'package:flutter/material.dart';

/// Photo of the attendance evidence, with a muted fallback when the file
/// cannot be decoded.
class AttendancePhoto extends StatelessWidget {
  final String path;
  final BoxFit fit;

  const AttendancePhoto({
    super.key,
    required this.path,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Image.file(
      File(path),
      fit: fit,
      semanticLabel: 'Foto bukti presensi',
      errorBuilder: (context, error, stackTrace) => ColoredBox(
        color: colorScheme.surfaceContainer,
        child: Center(
          child: Icon(
            Icons.broken_image_outlined,
            size: AppSizes.iconLg,
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

/// "Bukti presensi": the captured photo with its device time and coordinates,
/// shown while the capture waits for confirmation.
class AttendanceEvidencePreview extends StatelessWidget {
  final AttendanceEvidence evidence;

  const AttendanceEvidencePreview({super.key, required this.evidence});

  @override
  Widget build(BuildContext context) {
    final location = evidence.location;
    final takenAt = evidence.photoTakenAt;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 4 / 3,
            child: AttendancePhoto(path: evidence.photoPath),
          ),
          Padding(
            padding: AppSpacing.card,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Detail(
                  label: 'Waktu foto (perangkat)',
                  value:
                      '${EmployeeTimeFormat.longDate(takenAt)}, '
                      '${EmployeeTimeFormat.clock(takenAt)}',
                ),
                const SizedBox(height: AppSpacing.md),
                _Detail(
                  label: 'Koordinat foto',
                  value:
                      '${location.latitude.toStringAsFixed(6)}, '
                      '${location.longitude.toStringAsFixed(6)} '
                      '(±${location.accuracyMeters.toStringAsFixed(0)} m)',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Detail extends StatelessWidget {
  final String label;
  final String value;

  const _Detail({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
