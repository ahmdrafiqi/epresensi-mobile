import 'package:e_presensimobile/app/theme/app_colors.dart';
import 'package:e_presensimobile/features/attendance/models/attendance_preview_data.dart';
import 'package:flutter/material.dart';

class AttendancePage extends StatefulWidget {
  const AttendancePage({super.key});

  @override
  State<AttendancePage> createState() => _AttendancePageState();
}

class _AttendancePageState extends State<AttendancePage> {
  _AttendanceStatus _status = _AttendanceStatus.notCheckedIn;
  bool _faceVerified = false;
  DateTime? _checkInTime;
  DateTime? _checkOutTime;

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _simulateFaceVerification() {
    setState(() => _faceVerified = true);
    _showMessage('Verifikasi simulasi siap. Kamera belum terhubung.');
  }

  void _simulateCheckIn() {
    if (_status != _AttendanceStatus.notCheckedIn) {
      _showMessage('Simulasi absensi hari ini sudah dimulai.');
      return;
    }
    if (!_faceVerified) {
      _showMessage('Selesaikan verifikasi wajah simulasi terlebih dahulu.');
      return;
    }

    setState(() {
      _status = _AttendanceStatus.checkedIn;
      _checkInTime = DateTime.now();
    });
    _showMessage('Simulasi absen masuk tersimpan di layar saja.');
  }

  void _simulateCheckOut() {
    if (_status != _AttendanceStatus.checkedIn) {
      _showMessage('Simulasikan absen masuk terlebih dahulu.');
      return;
    }

    setState(() {
      _status = _AttendanceStatus.checkedOut;
      _checkOutTime = DateTime.now();
    });
    _showMessage('Simulasi absen pulang tersimpan di layar saja.');
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final preview = AttendancePreviewData.sample;

    return CustomScrollView(
      slivers: [
        SliverAppBar(
          pinned: true,
          elevation: 0,
          scrolledUnderElevation: 0,
          surfaceTintColor: AppColors.transparent,
          backgroundColor: AppColors.card,
          title: Text(
            'Presensi',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: AppColors.primaryNavy,
              fontWeight: FontWeight.w700,
            ),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: const _DemoPill(
                  label: 'DEMO UI',
                  color: AppColors.info,
                  backgroundColor: AppColors.background,
                ),
              ),
            ),
          ],
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              _buildTimeCard(now),
              const SizedBox(height: 14),
              _buildLocationCard(preview),
              const SizedBox(height: 14),
              _buildFaceVerificationCard(),
              const SizedBox(height: 18),
              _buildAttendanceActions(),
              const SizedBox(height: 14),
              _buildDemoNotice(),
            ]),
          ),
        ),
      ],
    );
  }

  Widget _buildTimeCard(DateTime now) {
    final statusPill = switch (_status) {
      _AttendanceStatus.notCheckedIn => const _DemoPill(
        label: 'BELUM ABSEN',
        color: AppColors.textSecondary,
        backgroundColor: AppColors.background,
      ),
      _AttendanceStatus.checkedIn => _DemoPill(
        label: 'SUDAH MASUK',
        color: AppColors.success,
        backgroundColor: AppColors.success.withValues(alpha: 0.12),
      ),
      _AttendanceStatus.checkedOut => _DemoPill(
        label: 'SELESAI',
        color: AppColors.info,
        backgroundColor: AppColors.info.withValues(alpha: 0.12),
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
                const SizedBox(height: 4),
                Text(
                  '${_formatTime(now)} WIB',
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

  Widget _buildLocationCard(AttendancePreviewData preview) {
    return _AttendanceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.primaryRed.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.location_on_rounded,
                  color: AppColors.primaryRed,
                  size: 22,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Lokasi kantor',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.primaryNavy,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${preview.officeName} · ${preview.siteName}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _DemoPill(
                label: 'CONTOH',
                color: AppColors.success,
                backgroundColor: AppColors.success.withValues(alpha: 0.12),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: AspectRatio(aspectRatio: 2.15, child: const _MapPreview()),
          ),
          const SizedBox(height: 11),
          Row(
            children: [
              const Icon(
                Icons.radar_rounded,
                size: 16,
                color: AppColors.success,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Area kantor · ${preview.geofenceRadius}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.primaryNavy,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                'LOKASI CONTOH',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.35,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFaceVerificationCard() {
    final statusColor = _faceVerified
        ? AppColors.success
        : AppColors.textSecondary;

    return _AttendanceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Verifikasi Wajah',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: AppColors.primaryNavy,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Icon(
                _faceVerified
                    ? Icons.check_circle_rounded
                    : Icons.face_retouching_natural_rounded,
                size: 17,
                color: statusColor,
              ),
              const SizedBox(width: 5),
              Text(
                _faceVerified ? 'Siap (simulasi)' : 'Belum diverifikasi',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: statusColor, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Center(
            child: SizedBox(
              width: 174,
              height: 158,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppColors.background,
                          AppColors.textSecondary.withValues(alpha: 0.18),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.border, width: 2),
                    ),
                  ),
                  Positioned.fill(
                    child: CustomPaint(painter: _FaceGuidePainter()),
                  ),
                  Icon(
                    _faceVerified
                        ? Icons.face_rounded
                        : Icons.person_outline_rounded,
                    size: 62,
                    color: AppColors.textSecondary,
                  ),
                  Positioned(
                    bottom: 8,
                    child: Tooltip(
                      message: 'Simulasikan verifikasi wajah',
                      child: Material(
                        color: AppColors.primaryRed,
                        shape: const CircleBorder(),
                        child: InkWell(
                          onTap: _simulateFaceVerification,
                          customBorder: const CircleBorder(),
                          child: const SizedBox(
                            width: 44,
                            height: 44,
                            child: Icon(
                              Icons.camera_alt_outlined,
                              color: AppColors.whitePrimary,
                              size: 20,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Center(
            child: Text(
              'Tombol kamera hanya mengubah status simulasi.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAttendanceActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 50,
          child: FilledButton.icon(
            onPressed: _simulateCheckIn,
            icon: const Icon(Icons.login_rounded, size: 19),
            label: Text(
              _checkInTime == null
                  ? 'Absen Masuk'
                  : 'Masuk · ${_formatTime(_checkInTime!)} WIB',
            ),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primaryRed,
              foregroundColor: AppColors.whitePrimary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(13),
              ),
            ),
          ),
        ),
        const SizedBox(height: 9),
        SizedBox(
          height: 48,
          child: OutlinedButton.icon(
            onPressed: _simulateCheckOut,
            icon: const Icon(Icons.logout_rounded, size: 19),
            label: Text(
              _checkOutTime == null
                  ? 'Absen Pulang'
                  : 'Pulang · ${_formatTime(_checkOutTime!)} WIB',
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primaryRed,
              side: const BorderSide(color: AppColors.primaryRed),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(13),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDemoNotice() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.info.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_rounded, color: AppColors.info, size: 18),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              'Pratinjau UI: GPS, kamera, dan pencatatan absensi belum '
              'terhubung. Semua aksi hanya simulasi lokal.',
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

class _AttendanceCard extends StatelessWidget {
  final Widget child;

  const _AttendanceCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(17),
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

class _DemoPill extends StatelessWidget {
  final String label;
  final Color color;
  final Color backgroundColor;

  const _DemoPill({
    required this.label,
    required this.color,
    required this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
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

class _MapPreview extends StatelessWidget {
  const _MapPreview();

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const CustomPaint(painter: _MapPreviewPainter()),
        Center(
          child: Container(
            width: 86,
            height: 86,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.success.withValues(alpha: 0.15),
              border: Border.all(
                color: AppColors.success.withValues(alpha: 0.7),
                width: 1.5,
              ),
            ),
            child: const Center(
              child: Icon(
                Icons.location_on_rounded,
                color: AppColors.primaryRed,
                size: 34,
                shadows: [
                  Shadow(
                    color: AppColors.whitePrimary,
                    blurRadius: 5,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          left: 10,
          top: 10,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.card.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'AREA KERJA',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: AppColors.primaryNavy,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
              ),
            ),
          ),
        ),
        Positioned(
          right: 9,
          bottom: 9,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.primaryNavy.withValues(alpha: 0.78),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'PETA ILUSTRASI',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: AppColors.whitePrimary,
                fontSize: 9,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.35,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MapPreviewPainter extends CustomPainter {
  const _MapPreviewPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final background = Paint()
      ..shader = LinearGradient(
        colors: [
          AppColors.primaryNavy,
          AppColors.primaryNavy.withValues(alpha: 0.9),
          AppColors.success,
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(bounds);
    canvas.drawRect(bounds, background);

    final parkPaint = Paint()
      ..color = AppColors.success.withValues(alpha: 0.28);
    canvas.drawOval(
      Rect.fromLTWH(
        size.width * 0.58,
        size.height * 0.12,
        size.width * 0.46,
        size.height * 0.62,
      ),
      parkPaint,
    );
    canvas.drawOval(
      Rect.fromLTWH(
        size.width * 0.04,
        size.height * 0.58,
        size.width * 0.48,
        size.height * 0.46,
      ),
      parkPaint,
    );

    final roadPaint = Paint()
      ..color = AppColors.whitePrimary.withValues(alpha: 0.78)
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final road = Path()
      ..moveTo(-size.width * 0.08, size.height * 0.74)
      ..cubicTo(
        size.width * 0.25,
        size.height * 0.64,
        size.width * 0.38,
        size.height * 0.34,
        size.width * 0.67,
        size.height * 0.4,
      )
      ..cubicTo(
        size.width * 0.83,
        size.height * 0.44,
        size.width * 0.89,
        size.height * 0.19,
        size.width * 1.08,
        size.height * 0.12,
      );
    canvas.drawPath(road, roadPaint);

    final roadEdgePaint = Paint()
      ..color = AppColors.whitePrimary.withValues(alpha: 0.9)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    canvas.drawPath(road, roadEdgePaint);

    final buildingPaint = Paint()
      ..color = AppColors.whitePrimary.withValues(alpha: 0.22);
    for (var row = 0; row < 2; row++) {
      for (var column = 0; column < 4; column++) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              size.width * (0.12 + column * 0.17),
              size.height * (0.13 + row * 0.2),
              size.width * 0.1,
              size.height * 0.1,
            ),
            const Radius.circular(3),
          ),
          buildingPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _MapPreviewPainter oldDelegate) => false;
}

class _FaceGuidePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final guidePaint = Paint()
      ..color = AppColors.whitePrimary.withValues(alpha: 0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final oval = Path()
      ..addOval(
        Rect.fromLTWH(
          size.width * 0.2,
          size.height * 0.1,
          size.width * 0.6,
          size.height * 0.72,
        ),
      );
    for (final metric in oval.computeMetrics()) {
      const dashLength = 5.0;
      const dashSpacing = 4.0;
      for (
        var distance = 0.0;
        distance < metric.length;
        distance += dashLength + dashSpacing
      ) {
        final end = distance + dashLength < metric.length
            ? distance + dashLength
            : metric.length;
        canvas.drawPath(metric.extractPath(distance, end), guidePaint);
      }
    }

    final cornerPaint = Paint()
      ..color = AppColors.whitePrimary.withValues(alpha: 0.65)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    const cornerSize = 14.0;
    final left = size.width * 0.12;
    final right = size.width * 0.88;
    final top = size.height * 0.14;
    final bottom = size.height * 0.78;
    for (final x in [left, right]) {
      final direction = x == left ? 1 : -1;
      canvas.drawLine(
        Offset(x, top),
        Offset(x + direction * cornerSize, top),
        cornerPaint,
      );
      canvas.drawLine(
        Offset(x, bottom),
        Offset(x + direction * cornerSize, bottom),
        cornerPaint,
      );
    }
    canvas.drawLine(
      Offset(left, top),
      Offset(left, top + cornerSize),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(right, top),
      Offset(right, top + cornerSize),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(left, bottom),
      Offset(left, bottom - cornerSize),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(right, bottom),
      Offset(right, bottom - cornerSize),
      cornerPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _FaceGuidePainter oldDelegate) => false;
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
  return '${weekdays[date.weekday - 1]}, ${date.day} '
      '${months[date.month - 1]} ${date.year}';
}

String _formatTime(DateTime time) {
  return '${time.hour.toString().padLeft(2, '0')}.'
      '${time.minute.toString().padLeft(2, '0')}';
}
