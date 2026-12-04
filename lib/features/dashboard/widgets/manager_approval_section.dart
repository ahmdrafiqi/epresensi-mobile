import 'package:e_presensimobile/app/theme/app_colors.dart';
import 'package:e_presensimobile/features/dashboard/models/dashboard_request.dart';
import 'package:e_presensimobile/features/dashboard/widgets/dashboard_section_state.dart';
import 'package:e_presensimobile/features/dashboard/widgets/request_summary_card.dart';
import 'package:e_presensimobile/shared/widgets/quick_access_button.dart';
import 'package:e_presensimobile/shared/widgets/section_title.dart';
import 'package:flutter/material.dart';

class ManagerQuickAccessSection extends StatelessWidget {
  const ManagerQuickAccessSection({super.key});

  void _showNotConnected(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Approval belum terhubung ke server.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SectionTitle(title: 'Akses Cepat'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                child: QuickAccessButton(
                  icon: Icons.event_available_outlined,
                  label: 'Approval Cuti',
                  iconColor: AppColors.leaveGreen,
                  iconBackgroundColor: AppColors.leaveGreenSoft,
                  onTap: () => _showNotConnected(context),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: QuickAccessButton(
                  icon: Icons.verified_outlined,
                  label: 'Approval Izin',
                  iconColor: AppColors.primaryRed,
                  iconBackgroundColor: AppColors.historyRedSoft,
                  onTap: () => _showNotConnected(context),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class ManagerApprovalSection extends StatelessWidget {
  final List<DashboardRequest> requests;
  final DashboardSectionStatus? status;
  final VoidCallback? onRetry;

  const ManagerApprovalSection({
    super.key,
    this.requests = const [],
    this.status,
    this.onRetry,
  });

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final contentStatus =
        status ?? (requests.isEmpty ? DashboardSectionStatus.empty : null);

    return Column(
      children: [
        SectionTitle(
          title: 'Daftar Menunggu Persetujuan',
          actionLabel: requests.isEmpty ? null : 'Lihat Semua',
          onActionTap: requests.isEmpty
              ? null
              : () => _showMessage(
                  context,
                  'Daftar pengajuan belum terhubung ke server.',
                ),
        ),
        if (contentStatus != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            child: DashboardSectionState(
              status: contentStatus,
              title: switch (contentStatus) {
                DashboardSectionStatus.loading => 'Memuat daftar persetujuan',
                DashboardSectionStatus.empty => 'Tidak ada pengajuan menunggu',
                DashboardSectionStatus.error =>
                  'Daftar persetujuan gagal dimuat',
              },
              message: switch (contentStatus) {
                DashboardSectionStatus.loading => 'Mohon tunggu sebentar.',
                DashboardSectionStatus.empty =>
                  'Pengajuan yang perlu ditinjau akan tampil di sini.',
                DashboardSectionStatus.error =>
                  'Periksa koneksi, lalu coba muat ulang data.',
              },
              onRetry: onRetry,
            ),
          ),
        if (contentStatus == null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            child: Column(
              children: [
                for (var index = 0; index < requests.length; index++) ...[
                  if (index > 0) const SizedBox(height: 12),
                  RequestSummaryCard(
                    request: requests[index],
                    showApprovalActions: true,
                    onDetailTap: () =>
                        _showRequestDetails(context, requests[index]),
                    onApproveTap: () => _showMessage(
                      context,
                      'Approval belum terhubung ke server.',
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }

  void _showRequestDetails(BuildContext context, DashboardRequest request) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(request.employeeName),
        content: Text('${request.type}\n${request.date}\n${request.subtitle}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            ),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }
}
