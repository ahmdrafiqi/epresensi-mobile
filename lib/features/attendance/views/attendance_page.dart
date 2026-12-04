import 'dart:io';

import 'package:e_presensimobile/app/theme/app_colors.dart';
import 'package:e_presensimobile/features/attendance/data/attendance_capture_service.dart';
import 'package:e_presensimobile/features/attendance/models/attendance_capture.dart';
import 'package:e_presensimobile/features/notifications/widgets/notification_header_button.dart';
import 'package:e_presensimobile/shared/widgets/app_page_header.dart';
import 'package:e_presensimobile/shared/widgets/staggered_entrance_list.dart';
import 'package:flutter/material.dart';

class AttendancePage extends StatefulWidget {
  final AttendanceCaptureService? captureService;

  const AttendancePage({super.key, this.captureService});

  @override
  State<AttendancePage> createState() => _AttendancePageState();
}

class _AttendancePageState extends State<AttendancePage> {
  late final AttendanceCaptureService _captureService;

  _AttendanceStatus _status = _AttendanceStatus.notCheckedIn;
  _AttendanceAction? _pendingAction;
  AttendanceLocation? _location;
  AttendanceEvidence? _evidence;
  DateTime? _checkInTime;
  DateTime? _checkOutTime;
  String? _locationError;
  String? _captureError;
  bool _isLocating = false;
  bool _isPreparingAttendance = false;

  @override
  void initState() {
    super.initState();
    _captureService = widget.captureService ?? DeviceAttendanceCaptureService();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _refreshLocation() async {
    if (_isLocating || _isPreparingAttendance) return;

    setState(() {
      _isLocating = true;
      _locationError = null;
    });

    try {
      final location = await _captureService.getCurrentLocation();
      if (!mounted) return;
      setState(() {
        _location = location;
        _isLocating = false;
      });
    } on AttendanceCaptureException catch (error) {
      if (!mounted) return;
      setState(() {
        _locationError = error.message;
        _isLocating = false;
      });
      _showMessage(error.message);
    }
  }

  Future<void> _beginAttendanceCapture(_AttendanceAction action) async {
    if (_isPreparingAttendance) return;
    if (action == _AttendanceAction.checkIn &&
        _status != _AttendanceStatus.notCheckedIn) {
      return;
    }
    if (action == _AttendanceAction.checkOut &&
        _status != _AttendanceStatus.checkedIn) {
      return;
    }

    setState(() {
      _isPreparingAttendance = true;
      _locationError = null;
      _captureError = null;
      _pendingAction = null;
      _evidence = null;
    });

    final location = await _getLocationForAttendance();
    if (location == null) return;

    String? photoPath;
    try {
      photoPath = await _captureService.takePhoto();
    } on AttendanceCaptureException catch (error) {
      if (!mounted) return;
      setState(() {
        _captureError = error.message;
        _isPreparingAttendance = false;
      });
      _showMessage(error.message);
      return;
    }
    if (!mounted) return;

    final photo = photoPath;
    if (photo == null) {
      setState(() => _isPreparingAttendance = false);
      _showMessage('Pengambilan foto dibatalkan. Presensi belum dicatat.');
      return;
    }

    setState(() {
      _evidence = AttendanceEvidence(
        photoPath: photo,
        location: location,
        photoTakenAt: DateTime.now(),
      );
      _pendingAction = action;
      _isPreparingAttendance = false;
    });
  }

  Future<AttendanceLocation?> _getLocationForAttendance() async {
    try {
      final location = await _captureService.getCurrentLocation();
      if (!mounted) return null;
      setState(() => _location = location);
      return location;
    } on AttendanceCaptureException catch (error) {
      if (!mounted) return null;
      setState(() {
        _locationError = error.message;
        _isPreparingAttendance = false;
      });
      _showMessage(error.message);
      return null;
    }
  }

  void _confirmAttendance() {
    final evidence = _evidence;
    final action = _pendingAction;
    if (evidence == null || action == null) {
      _showMessage('Ambil foto dan lokasi sebelum mengonfirmasi presensi.');
      return;
    }

    if (action == _AttendanceAction.checkIn &&
        _status != _AttendanceStatus.notCheckedIn) {
      _showMessage('Absen masuk hari ini sudah dimulai.');
      return;
    }
    if (action == _AttendanceAction.checkOut &&
        _status != _AttendanceStatus.checkedIn) {
      _showMessage('Lakukan absen masuk terlebih dahulu.');
      return;
    }

    setState(() {
      if (action == _AttendanceAction.checkIn) {
        _status = _AttendanceStatus.checkedIn;
        _checkInTime = evidence.photoTakenAt;
      } else {
        _status = _AttendanceStatus.checkedOut;
        _checkOutTime = evidence.photoTakenAt;
      }
      _pendingAction = null;
    });
    _showMessage(
      'Pratinjau presensi disiapkan di perangkat. Data belum dikirim ke server.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();

    return CustomScrollView(
      slivers: [
        AppPageHeader(
          title: 'Presensi',
          centerTitle: true,
          actions: const [
            Padding(
              padding: EdgeInsets.only(right: 16),
              child: NotificationHeaderButton(),
            ),
          ],
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          sliver: SliverToBoxAdapter(
            child: StaggeredEntranceList(
              spacingAfter: const [24, 24, 24, 24, 0],
              children: [
                _buildTimeCard(now),
                _buildLocationCard(),
                _buildPhotoCard(),
                _buildAttendanceActions(),
                _buildLocalOnlyNotice(),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTimeCard(DateTime now) {
    final statusPill = switch (_status) {
      _AttendanceStatus.notCheckedIn => const _StatusPill(
        label: 'BELUM ABSEN',
        color: AppColors.textSecondary,
        backgroundColor: AppColors.background,
      ),
      _AttendanceStatus.checkedIn => const _StatusPill(
        label: 'BELUM TERKIRIM',
        color: AppColors.warning,
        backgroundColor: Color(0x1FF59E0B),
      ),
      _AttendanceStatus.checkedOut => const _StatusPill(
        label: 'PRATINJAU LOKAL',
        color: AppColors.info,
        backgroundColor: Color(0x1F3B82F6),
      ),
    };

    return _AttendanceCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _formatDate(now),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${_formatTime(now)} · waktu perangkat',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: AppColors.primaryRed,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          statusPill,
        ],
      ),
    );
  }

  Widget _buildLocationCard() {
    final isLoading = _isLocating || _isPreparingAttendance;
    return _AttendanceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _LeadingIcon(
                icon: Icons.location_on_rounded,
                color: AppColors.primaryRed,
                backgroundColor: AppColors.primaryRed.withValues(alpha: 0.12),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Lokasi GPS',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: AppColors.primaryNavy,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _location == null
                          ? 'Lokasi perangkat saat ini'
                          : 'Akurasi ±${_location!.accuracyMeters.toStringAsFixed(0)} m',
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              if (isLoading)
                const SizedBox(
                  width: 40,
                  height: 40,
                  child: Padding(
                    padding: EdgeInsets.all(8),
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              else
                IconButton(
                  tooltip: 'Perbarui lokasi GPS',
                  onPressed: _refreshLocation,
                  icon: const Icon(Icons.refresh_rounded),
                  color: AppColors.primaryRed,
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (_location != null) ...[
            _LocationCoordinate(
              label: 'Latitude',
              value: _location!.latitude.toStringAsFixed(6),
            ),
            const SizedBox(height: 8),
            _LocationCoordinate(
              label: 'Longitude',
              value: _location!.longitude.toStringAsFixed(6),
            ),
            const SizedBox(height: 12),
            Text(
              'Diambil ${_formatTime(_location!.recordedAt)} · waktu perangkat',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.textSecondary),
            ),
          ] else
            _LocationMessage(
              message: _locationError ?? 'Ambil lokasi GPS untuk melihat koordinat. Izin akan diminta saat diperlukan.',
              isError: _locationError != null,
            ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: isLoading ? null : _refreshLocation,
              icon: const Icon(Icons.my_location_rounded, size: 18),
              label: Text(isLoading ? 'Mencari lokasi...' : 'Perbarui lokasi'),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primaryRed,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhotoCard() {
    final evidence = _evidence;
    return _AttendanceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const _LeadingIcon(
                icon: Icons.camera_alt_rounded,
                color: AppColors.primaryNavy,
                backgroundColor: AppColors.background,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Foto bukti presensi',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: AppColors.primaryNavy,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              _StatusPill(
                label: evidence == null ? 'BELUM DIAMBIL' : 'SIAP DITINJAU',
                color: evidence == null
                    ? AppColors.textSecondary
                    : AppColors.success,
                backgroundColor: evidence == null
                    ? AppColors.background
                    : AppColors.success.withValues(alpha: 0.12),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_isPreparingAttendance)
            const _LocationMessage(
              message: 'Mengambil lokasi dan membuka kamera...',
              isLoading: true,
            )
          else if (evidence != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: AspectRatio(
                aspectRatio: 4 / 3,
                child: Image.file(
                  File(evidence.photoPath),
                  fit: BoxFit.cover,
                  semanticLabel: 'Foto bukti presensi',
                  errorBuilder: (context, error, stackTrace) =>
                      const ColoredBox(
                        color: AppColors.background,
                        child: Center(
                          child: Icon(
                            Icons.broken_image_outlined,
                            color: AppColors.textSecondary,
                            size: 32,
                          ),
                        ),
                      ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            _EvidenceDetail(
              icon: Icons.schedule_rounded,
              label: 'Waktu foto · perangkat',
              value:
                  '${_formatDate(evidence.photoTakenAt)}, ${_formatTime(evidence.photoTakenAt)}',
            ),
            const SizedBox(height: 8),
            _EvidenceDetail(
              icon: Icons.location_on_outlined,
              label: 'Koordinat foto',
              value:
                  '${evidence.location.latitude.toStringAsFixed(6)}, '
                  '${evidence.location.longitude.toStringAsFixed(6)} '
                  '(±${evidence.location.accuracyMeters.toStringAsFixed(0)} m)',
            ),
            if (_pendingAction != null) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => _beginAttendanceCapture(_pendingAction!),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Ambil ulang foto dan lokasi'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primaryRed,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                ),
              ),
            ],
          ] else
            _LocationMessage(
              message:
                  _captureError ??
                  'Foto akan diambil dari kamera saat kamu memulai presensi.',
              isError: _captureError != null,
              errorIcon: Icons.camera_alt_outlined,
            ),
        ],
      ),
    );
  }

  Widget _buildAttendanceActions() {
    final hasPendingCheckIn =
        _pendingAction == _AttendanceAction.checkIn && _evidence != null;
    final hasPendingCheckOut =
        _pendingAction == _AttendanceAction.checkOut && _evidence != null;
    final canCheckIn = _status == _AttendanceStatus.notCheckedIn;
    final canCheckOut = _status == _AttendanceStatus.checkedIn;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 48,
          child: FilledButton.icon(
            onPressed: _isPreparingAttendance || !canCheckIn
                ? null
                : hasPendingCheckIn
                ? _confirmAttendance
                : () => _beginAttendanceCapture(_AttendanceAction.checkIn),
            icon: Icon(
              hasPendingCheckIn
                  ? Icons.check_rounded
                  : Icons.camera_alt_outlined,
              size: 19,
            ),
            label: Text(
              hasPendingCheckIn
                  ? 'Konfirmasi Absen Masuk'
                  : _checkInTime == null
                  ? 'Absen Masuk · Ambil foto'
                  : 'Pratinjau masuk · ${_formatTime(_checkInTime!)}',
            ),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primaryRed,
              foregroundColor: AppColors.whitePrimary,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 48,
          child: OutlinedButton.icon(
            onPressed: _isPreparingAttendance || !canCheckOut
                ? null
                : hasPendingCheckOut
                ? _confirmAttendance
                : () => _beginAttendanceCapture(_AttendanceAction.checkOut),
            icon: Icon(
              hasPendingCheckOut ? Icons.check_rounded : Icons.logout_rounded,
              size: 19,
            ),
            label: Text(
              hasPendingCheckOut
                  ? 'Konfirmasi Absen Pulang'
                  : _checkOutTime == null
                  ? 'Absen Pulang · Ambil foto'
                  : 'Pratinjau pulang · ${_formatTime(_checkOutTime!)}',
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primaryRed,
              side: const BorderSide(color: AppColors.primaryRed),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLocalOnlyNotice() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.info.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            color: AppColors.info,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Foto, lokasi, dan waktu saat ini hanya ditampilkan di perangkat. '
              'Pengiriman absensi ke server belum tersedia.',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.info, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

enum _AttendanceStatus { notCheckedIn, checkedIn, checkedOut }

enum _AttendanceAction { checkIn, checkOut }

class _AttendanceCard extends StatelessWidget {
  final Widget child;

  const _AttendanceCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _LeadingIcon extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color backgroundColor;

  const _LeadingIcon({
    required this.icon,
    required this.color,
    required this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: color, size: 22),
    );
  }
}

class _LocationCoordinate extends StatelessWidget {
  final String label;
  final String value;

  const _LocationCoordinate({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 88,
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: AppColors.textSecondary),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.primaryNavy,
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}

class _LocationMessage extends StatelessWidget {
  final String message;
  final bool isError;
  final bool isLoading;
  final IconData? errorIcon;

  const _LocationMessage({
    required this.message,
    this.isError = false,
    this.isLoading = false,
    this.errorIcon,
  });

  @override
  Widget build(BuildContext context) {
    final color = isError ? AppColors.primaryRed : AppColors.textSecondary;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isError
            ? AppColors.primaryRed.withValues(alpha: 0.06)
            : AppColors.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          if (isLoading)
            const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else
            Icon(
              isError
                  ? errorIcon ?? Icons.location_disabled_outlined
                  : Icons.info_outline_rounded,
              color: color,
              size: 20,
            ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: color, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

class _EvidenceDetail extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _EvidenceDetail({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: AppColors.textSecondary),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.primaryNavy,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String label;
  final Color color;
  final Color backgroundColor;

  const _StatusPill({
    required this.label,
    required this.color,
    required this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}

String _formatDate(DateTime date) {
  const weekdays = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];
  const months = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];
  return '${weekdays[date.weekday - 1]}, ${date.day} ${months[date.month - 1]} ${date.year}';
}

String _formatTime(DateTime time) {
  final hour = time.hour.toString().padLeft(2, '0');
  final minute = time.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}
