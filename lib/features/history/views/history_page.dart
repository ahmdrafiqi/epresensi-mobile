import 'dart:math' as math;

import 'package:e_presensimobile/app/theme/app_colors.dart';
import 'package:e_presensimobile/features/notifications/widgets/notification_header_button.dart';
import 'package:e_presensimobile/shared/widgets/app_page_header.dart';
import 'package:e_presensimobile/shared/widgets/staggered_entrance_list.dart';
import 'package:flutter/material.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  _HistoryPeriod _selectedPeriod = _HistoryPeriod.week;

  String get _selectedPeriodLabel => switch (_selectedPeriod) {
    _HistoryPeriod.week => 'Minggu ini',
    _HistoryPeriod.month => 'Bulan ini',
    _HistoryPeriod.year => 'Tahun ini',
  };

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        const AppPageHeader(
          title: 'Riwayat',
          centerTitle: true,
          actions: [
            Padding(
              padding: EdgeInsets.only(right: 16),
              child: NotificationHeaderButton(),
            ),
          ],
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              StaggeredEntranceList(
                spacingAfter: const [24, 24, 0],
                children: [
                  _buildOverviewCard(context),
                  _buildPunctualityCard(context),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Riwayat 7 hari terakhir',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              color: AppColors.primaryNavy,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 12),
                      _buildRecentHistoryEmptyState(context),
                    ],
                  ),
                ],
              ),
            ]),
          ),
        ),
      ],
    );
  }

  Widget _buildPeriodSelector(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildPeriodOption(
              context,
              period: _HistoryPeriod.week,
              label: 'Minggu',
            ),
          ),
          Expanded(
            child: _buildPeriodOption(
              context,
              period: _HistoryPeriod.month,
              label: 'Bulan',
            ),
          ),
          Expanded(
            child: _buildPeriodOption(
              context,
              period: _HistoryPeriod.year,
              label: 'Tahun',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPeriodOption(
    BuildContext context, {
    required _HistoryPeriod period,
    required String label,
  }) {
    final isSelected = _selectedPeriod == period;
    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: ExcludeSemantics(
        child: Material(
          color: AppColors.transparent,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            onTap: () => setState(() => _selectedPeriod = period),
            borderRadius: BorderRadius.circular(10),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeInOut,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.primaryRed
                    : AppColors.transparent,
                borderRadius: BorderRadius.circular(10),
                boxShadow: isSelected
                    ? const [
                        BoxShadow(
                          color: AppColors.shadow,
                          blurRadius: 6,
                          offset: Offset(0, 2),
                        ),
                      ]
                    : null,
              ),
              child: Text(
                label,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: isSelected
                      ? AppColors.whitePrimary
                      : AppColors.textSecondary,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOverviewCard(BuildContext context) {
    return _HistoryCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Ringkasan absensi',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: AppColors.primaryNavy,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          _buildPeriodSelector(context),
          const SizedBox(height: 16),
          Text(
            _selectedPeriodLabel,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: SizedBox(
              width: 112,
              height: 112,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const CustomPaint(
                    size: Size.square(112),
                    painter: _EmptyOverviewPainter(),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '—%',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppColors.primaryNavy,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'hadir',
                        style: Theme.of(context).textTheme.labelSmall
                            ?.copyWith(color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final itemWidth = (constraints.maxWidth - 12) / 2;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _OverviewLegendItem(
                    width: itemWidth,
                    label: 'Hadir',
                    color: AppColors.success,
                  ),
                  _OverviewLegendItem(
                    width: itemWidth,
                    label: 'Izin',
                    color: AppColors.info,
                  ),
                  _OverviewLegendItem(
                    width: itemWidth,
                    label: 'Cuti',
                    color: AppColors.leaveGreen,
                  ),
                  _OverviewLegendItem(
                    width: itemWidth,
                    label: 'Tanpa keterangan',
                    color: AppColors.primaryRed,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          Text(
            'Persentase berdasarkan hari kerja. Grafik terisi setelah data riwayat tersedia.',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildPunctualityCard(BuildContext context) {
    return _HistoryCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Ketepatan waktu',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: AppColors.primaryNavy,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _selectedPeriodLabel,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Container(
              height: 12,
              decoration: BoxDecoration(
                color: AppColors.background,
                border: Border.all(color: AppColors.border),
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _PunctualityLegendItem(
                  label: 'Tepat waktu',
                  color: AppColors.success,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _PunctualityLegendItem(
                  label: 'Telat',
                  color: AppColors.warning,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Persentase ketepatan waktu ditampilkan setelah data tersedia.',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentHistoryEmptyState(BuildContext context) {
    return _HistoryCard(
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.historyRedSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.event_note_outlined,
              color: AppColors.primaryRed,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Belum ada riwayat kehadiran',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.primaryNavy,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Data 7 hari terakhir akan muncul di sini setelah tersedia.',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

enum _HistoryPeriod { week, month, year }

class _HistoryCard extends StatelessWidget {
  final Widget child;

  const _HistoryCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: child,
    );
  }
}

class _OverviewLegendItem extends StatelessWidget {
  final double width;
  final String label;
  final Color color;

  const _OverviewLegendItem({
    required this.width,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Row(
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
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.primaryNavy),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '—%',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _PunctualityLegendItem extends StatelessWidget {
  final String label;
  final Color color;

  const _PunctualityLegendItem({required this.label, required this.color});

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
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: AppColors.primaryNavy),
          ),
        ),
        Text(
          '—%',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _EmptyOverviewPainter extends CustomPainter {
  const _EmptyOverviewPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 8;
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = AppColors.border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 12,
    );
  }

  @override
  bool shouldRepaint(covariant _EmptyOverviewPainter oldDelegate) => false;
}
