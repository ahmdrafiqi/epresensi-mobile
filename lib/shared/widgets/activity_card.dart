import 'package:e_presensimobile/app/theme/app_colors.dart';
import 'package:flutter/material.dart';

import 'activity.dart';

class ActivityCard extends StatelessWidget {
  final Activity activity;
  final VoidCallback? onDetailTap;

  const ActivityCard({super.key, required this.activity, this.onDetailTap});

  @override
  Widget build(BuildContext context) {
    final Color statusColor = activity.isLate
        ? AppColors.warning
        : AppColors.success;
    final Color statusBg = activity.isLate
        ? AppColors.warning.withValues(alpha: 0.12)
        : AppColors.success.withValues(alpha: 0.12);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                activity.isLate
                    ? Icons.warning_amber_rounded
                    : Icons.check_circle,
                color: statusColor,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      activity.title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      activity.date,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  activity.isLate ? 'TERLAMBAT' : 'HADIR',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'LOKASI',
            style: TextStyle(fontSize: 10, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 2),
          Text(
            activity.location,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
          if (onDetailTap != null) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: onDetailTap,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primaryRed,
                  side: const BorderSide(color: AppColors.primaryRed),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text('Lihat Detail'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
