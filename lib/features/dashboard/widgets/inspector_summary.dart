import 'package:e_presensimobile/app/theme/app_colors.dart';
import 'package:flutter/material.dart';

class InspectorSummary extends StatelessWidget {
  const InspectorSummary({super.key});

  static const _metrics = [
    _InspectorMetric(
      icon: Icons.assignment_outlined,
      value: '12',
      label: 'Menunggu Validasi',
      color: AppColors.primaryRed,
    ),
    _InspectorMetric(
      icon: Icons.pending_actions,
      value: '5',
      label: 'Lembur',
      color: AppColors.warning,
    ),
    _InspectorMetric(
      icon: Icons.work_outline,
      value: '3',
      label: 'Kunjungan Dinas',
      color: AppColors.info,
    ),
    _InspectorMetric(
      icon: Icons.event_available_outlined,
      value: '4',
      label: 'Cuti & Izin',
      color: AppColors.success,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text(
              'DATA CONTOH',
              style: TextStyle(
                color: AppColors.primaryNavy,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 1,
              ),
            ),
          ),
          GridView.builder(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _metrics.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.28,
            ),
            itemBuilder: (context, index) =>
                _InspectorMetricCard(metric: _metrics[index]),
          ),
        ],
      ),
    );
  }
}

class _InspectorMetric {
  final IconData icon;
  final String value;
  final String label;
  final Color color;

  const _InspectorMetric({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });
}

class _InspectorMetricCard extends StatelessWidget {
  final _InspectorMetric metric;

  const _InspectorMetricCard({required this.metric});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(15),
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
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: metric.color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(metric.icon, size: 19, color: metric.color),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                metric.value,
                style: const TextStyle(
                  fontSize: 26,
                  height: 1,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryNavy,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                metric.label,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.primaryNavy,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
