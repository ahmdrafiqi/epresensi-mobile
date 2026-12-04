import 'dart:math' as math;

import 'package:e_presensimobile/app/theme/app_colors.dart';
import 'package:flutter/material.dart';

class AttendanceBreakdownChart extends StatelessWidget {
  final int? onTimeCount;
  final int? lateCount;
  final int? absentCount;

  const AttendanceBreakdownChart({
    super.key,
    this.onTimeCount,
    this.lateCount,
    this.absentCount,
  });

  @override
  Widget build(BuildContext context) {
    final hasData =
        onTimeCount != null && lateCount != null && absentCount != null;
    final total = hasData ? onTimeCount! + lateCount! + absentCount! : null;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.card,
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Kehadiran Karyawan',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: AppColors.primaryNavy,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                SizedBox(
                  width: 112,
                  height: 112,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CustomPaint(
                        size: const Size.square(112),
                        painter: _AttendancePiePainter(
                          onTimeCount: hasData ? onTimeCount : null,
                          lateCount: hasData ? lateCount : null,
                          absentCount: hasData ? absentCount : null,
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            total?.toString() ?? '—',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  color: AppColors.primaryNavy,
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                          Text(
                            'karyawan',
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    children: [
                      _AttendanceLegendItem(
                        label: 'Hadir tepat waktu',
                        value: hasData ? onTimeCount.toString() : '—',
                        color: AppColors.success,
                      ),
                      const SizedBox(height: 12),
                      _AttendanceLegendItem(
                        label: 'Terlambat',
                        value: hasData ? lateCount.toString() : '—',
                        color: AppColors.warning,
                      ),
                      const SizedBox(height: 12),
                      _AttendanceLegendItem(
                        label: 'Tidak hadir',
                        value: hasData ? absentCount.toString() : '—',
                        color: AppColors.primaryRed,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (!hasData) ...[
              const SizedBox(height: 12),
              Text(
                'Grafik akan terisi setelah data API tersedia.',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AppColors.textSecondary),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AttendanceLegendItem extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _AttendanceLegendItem({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: AppColors.primaryNavy),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: AppColors.primaryNavy,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _AttendancePiePainter extends CustomPainter {
  final int? onTimeCount;
  final int? lateCount;
  final int? absentCount;

  const _AttendancePiePainter({
    required this.onTimeCount,
    required this.lateCount,
    required this.absentCount,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 1;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final values = [onTimeCount, lateCount, absentCount];
    final total = values.fold<int>(0, (sum, value) => sum + (value ?? 0));

    if (values.any((value) => value == null) || total == 0) {
      canvas.drawCircle(center, radius, Paint()..color = AppColors.background);
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = AppColors.border
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
      return;
    }

    final colors = [AppColors.success, AppColors.warning, AppColors.primaryRed];
    var startAngle = -math.pi / 2;
    for (var index = 0; index < values.length; index++) {
      final value = values[index]!;
      if (value == 0) continue;

      final sweepAngle = 2 * math.pi * value / total;
      canvas.drawArc(
        rect,
        startAngle,
        sweepAngle,
        true,
        Paint()..color = colors[index],
      );
      startAngle += sweepAngle;
    }
  }

  @override
  bool shouldRepaint(covariant _AttendancePiePainter oldDelegate) {
    return onTimeCount != oldDelegate.onTimeCount ||
        lateCount != oldDelegate.lateCount ||
        absentCount != oldDelegate.absentCount;
  }
}
