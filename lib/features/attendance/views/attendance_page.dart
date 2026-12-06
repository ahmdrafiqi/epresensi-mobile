import 'package:e_presensimobile/features/attendance/data/attendance_capture_service.dart';
import 'package:e_presensimobile/features/attendance/models/attendance_capture.dart';
import 'package:e_presensimobile/features/attendance/widgets/attendance_evidence_preview.dart';
import 'package:e_presensimobile/features/attendance/widgets/attendance_layout.dart';
import 'package:e_presensimobile/features/attendance/widgets/attendance_steps_card.dart';
import 'package:e_presensimobile/features/attendance/widgets/attendance_today_card.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/employee_time_format.dart';
import 'package:e_presensimobile/features/notifications/widgets/notification_header_button.dart';
import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:e_presensimobile/shared/widgets/app_page_header.dart';
import 'package:e_presensimobile/shared/widgets/staggered_entrance_list.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AttendancePage extends StatefulWidget {
  final AttendanceCaptureService? captureService;

  /// Clock for the "Presensi hari ini" card; injectable for tests.
  final DateTime Function() now;

  const AttendancePage({
    super.key,
    this.captureService,
    this.now = DateTime.now,
  });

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
  AttendanceCaptureException? _locationError;
  AttendanceCaptureException? _captureError;
  bool _isLocating = false;
  bool _isPreparingAttendance = false;

  // Presentation-only state: which action the steps describe, which part of
  // the capture is running, and a neutral notice (camera cancelled).
  _AttendanceAction? _captureAction;
  _CapturePhase _phase = _CapturePhase.idle;
  String? _photoNotice;

  @override
  void initState() {
    super.initState();
    _captureService = widget.captureService ?? DeviceAttendanceCaptureService();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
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
      // Shown inline under the location step only (no snackbar).
      setState(() {
        _locationError = error;
        _isLocating = false;
      });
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
      _captureAction = action;
      _phase = _CapturePhase.locating;
      _photoNotice = null;
    });

    final location = await _getLocationForAttendance();
    if (location == null) return;

    setState(() => _phase = _CapturePhase.camera);
    String? photoPath;
    try {
      photoPath = await _captureService.takePhoto();
    } on AttendanceCaptureException catch (error) {
      if (!mounted) return;
      setState(() {
        _captureError = error;
        _isPreparingAttendance = false;
        _phase = _CapturePhase.idle;
      });
      return;
    }
    if (!mounted) return;

    final photo = photoPath;
    if (photo == null) {
      setState(() {
        _isPreparingAttendance = false;
        _phase = _CapturePhase.idle;
        _photoNotice = 'Pengambilan foto dibatalkan. Presensi belum dicatat.';
      });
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
      _phase = _CapturePhase.idle;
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
        _locationError = error;
        _isPreparingAttendance = false;
        _phase = _CapturePhase.idle;
      });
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
    HapticFeedback.mediumImpact();
    _showMessage(
      action == _AttendanceAction.checkIn
          ? 'Absen masuk tersimpan di perangkat. Data belum dikirim ke server.'
          : 'Absen pulang tersimpan di perangkat. Data belum dikirim ke server.',
    );
  }

  Future<void> _openSettings(AttendanceSettingsTarget target) async {
    switch (target) {
      case AttendanceSettingsTarget.location:
        await _captureService.openLocationSettings();
      case AttendanceSettingsTarget.app:
        await _captureService.openAppSettings();
    }
  }

  // ---------------------------------------------------------------------------
  // Presentation
  // ---------------------------------------------------------------------------

  bool get _hasPendingEvidence => _pendingAction != null && _evidence != null;

  /// Last capture was confirmed: its evidence stays, nothing is pending.
  bool get _captureCompleted =>
      _evidence != null && _pendingAction == null && !_isPreparingAttendance;

  _AttendanceAction? get _nextAction => switch (_status) {
    _AttendanceStatus.notCheckedIn => _AttendanceAction.checkIn,
    _AttendanceStatus.checkedIn => _AttendanceAction.checkOut,
    _AttendanceStatus.checkedOut => null,
  };

  String _actionName(_AttendanceAction action) =>
      action == _AttendanceAction.checkIn ? 'Absen Masuk' : 'Absen Pulang';

  @override
  Widget build(BuildContext context) {
    final gutter = AttendanceLayout.gutter(context);
    final evidence = _evidence;

    return CustomScrollView(
      slivers: [
        AppPageHeader(
          title: 'Presensi',
          // Centered like every other tab header (app-wide convention,
          // covered by notifications_page_test). Switching to M3 left
          // alignment on Android must happen for all tabs at once.
          centerTitle: true,
          actions: const [
            Padding(
              padding: EdgeInsetsDirectional.only(end: AppSpacing.sm),
              child: NotificationHeaderButton(),
            ),
          ],
        ),
        SliverToBoxAdapter(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AttendanceLayout.maxContentWidth,
              ),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  gutter,
                  AppSpacing.lg,
                  gutter,
                  AppSpacing.xxl,
                ),
                // Fixed child count: the evidence slot collapses instead of
                // being removed, so the entrance animation does not replay.
                child: StaggeredEntranceList(
                  children: [
                    _buildTodayCard(),
                    _buildStepsSection(),
                    if (_hasPendingEvidence && evidence != null)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const AttendanceSectionHeader(
                            title: 'Bukti presensi',
                          ),
                          AttendanceEvidencePreview(evidence: evidence),
                        ],
                      )
                    else
                      const SizedBox.shrink(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTodayCard() {
    final pending = _hasPendingEvidence ? _pendingAction : null;
    final next = _nextAction;
    final failed =
        _captureAction != null &&
        (_locationError != null || _captureError != null);

    final String label;
    final VoidCallback? onPressed;
    if (_isPreparingAttendance) {
      label = _phase == _CapturePhase.camera
          ? 'Membuka kamera…'
          : 'Mencari lokasi…';
      onPressed = null;
    } else if (pending != null) {
      label = 'Konfirmasi ${_actionName(pending)}';
      onPressed = _confirmAttendance;
    } else if (next != null) {
      label = failed ? 'Coba lagi' : _actionName(next);
      onPressed = _isLocating ? null : () => _beginAttendanceCapture(next);
    } else {
      label = 'Presensi hari ini selesai';
      onPressed = null;
    }

    return AttendanceTodayCard(
      now: widget.now,
      status: switch (_status) {
        _AttendanceStatus.notCheckedIn => AttendanceDayStatus.notCheckedIn,
        _AttendanceStatus.checkedIn => AttendanceDayStatus.checkedIn,
        _AttendanceStatus.checkedOut => AttendanceDayStatus.checkedOut,
      },
      checkInTime: _checkInTime,
      checkOutTime: _checkOutTime,
      pendingEvidence: _hasPendingEvidence ? _evidence : null,
      primaryLabel: label,
      onPrimary: onPressed,
      isBusy: _isPreparingAttendance,
      onRetake: pending == null || _isPreparingAttendance
          ? null
          : () => _beginAttendanceCapture(pending),
    );
  }

  Widget _buildStepsSection() {
    final action = _captureAction ?? _nextAction ?? _AttendanceAction.checkOut;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AttendanceSectionHeader(
          title: 'Langkah ${_actionName(action).toLowerCase()}',
        ),
        AttendanceStepsCard(
          steps: [_locationStep(), _photoStep(), _confirmStep()],
        ),
      ],
    );
  }

  AttendanceStep _locationStep() {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final location = _location;
    final error = _locationError;
    final busy =
        _isLocating ||
        (_isPreparingAttendance && _phase == _CapturePhase.locating);

    final refreshButton = TextButton.icon(
      onPressed: busy || _isPreparingAttendance ? null : _refreshLocation,
      icon: const Icon(Icons.my_location_rounded, size: AppSizes.iconMd),
      label: const Text('Perbarui lokasi'),
    );

    if (busy) {
      return const AttendanceStep(
        title: 'Lokasi GPS',
        state: AttendanceStepState.inProgress,
        statusLabel: 'Sedang mengambil lokasi…',
      );
    }
    if (error != null) {
      return AttendanceStep(
        title: 'Lokasi GPS',
        state: AttendanceStepState.failed,
        statusLabel: 'Gagal',
        details: [
          AttendanceInlineMessage(
            message: error.message,
            tone: AttendanceMessageTone.error,
            actions: [?_settingsButton(error), refreshButton],
          ),
        ],
      );
    }
    if (location != null) {
      final latitude = location.latitude.toStringAsFixed(6);
      final longitude = location.longitude.toStringAsFixed(6);
      return AttendanceStep(
        title: 'Lokasi GPS',
        state: AttendanceStepState.done,
        statusLabel: 'Selesai',
        details: [
          Text(
            'Akurasi ±${location.accuracyMeters.toStringAsFixed(0)} m · '
            'diambil ${EmployeeTimeFormat.clock(location.recordedAt)}',
            style: muted,
          ),
          Text(
            'Lat $latitude · Long $longitude',
            semanticsLabel: 'Latitude $latitude, longitude $longitude',
            style: muted?.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: refreshButton,
          ),
        ],
      );
    }
    return AttendanceStep(
      title: 'Lokasi GPS',
      state: AttendanceStepState.pending,
      statusLabel: 'Belum diambil',
      details: [
        Text('Izin lokasi akan diminta saat presensi dimulai.', style: muted),
      ],
    );
  }

  AttendanceStep _photoStep() {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final error = _captureError;
    final evidence = _evidence;

    if (_isPreparingAttendance && _phase == _CapturePhase.camera) {
      return const AttendanceStep(
        title: 'Foto wajah',
        state: AttendanceStepState.inProgress,
        statusLabel: 'Membuka kamera…',
      );
    }
    if (error != null) {
      return AttendanceStep(
        title: 'Foto wajah',
        state: AttendanceStepState.failed,
        statusLabel: 'Gagal',
        details: [
          AttendanceInlineMessage(
            message: error.message,
            tone: AttendanceMessageTone.error,
            actions: [?_settingsButton(error)],
          ),
        ],
      );
    }
    if (evidence != null && !_isPreparingAttendance) {
      return AttendanceStep(
        title: 'Foto wajah',
        state: AttendanceStepState.done,
        statusLabel: 'Selesai',
        details: [
          Text(
            'Diambil ${EmployeeTimeFormat.clock(evidence.photoTakenAt)}',
            style: muted,
          ),
        ],
      );
    }
    final notice = _photoNotice;
    return AttendanceStep(
      title: 'Foto wajah',
      state: AttendanceStepState.pending,
      statusLabel: 'Belum diambil',
      details: [
        if (notice != null)
          AttendanceInlineMessage(message: notice)
        else
          Text('Kamera depan dibuka setelah lokasi didapat.', style: muted),
      ],
    );
  }

  AttendanceStep _confirmStep() {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    if (_hasPendingEvidence && !_isPreparingAttendance) {
      return AttendanceStep(
        title: 'Konfirmasi',
        state: AttendanceStepState.ready,
        statusLabel: 'Siap dikonfirmasi',
        details: [
          Text(
            'Periksa foto, lalu tekan Konfirmasi ${_actionName(_pendingAction!)}.',
            style: muted,
          ),
        ],
      );
    }
    if (_captureCompleted) {
      return AttendanceStep(
        title: 'Konfirmasi',
        state: AttendanceStepState.done,
        statusLabel: 'Selesai',
        details: [
          Text(
            'Tersimpan di perangkat, belum dikirim ke server.',
            style: muted,
          ),
        ],
      );
    }
    return const AttendanceStep(
      title: 'Konfirmasi',
      state: AttendanceStepState.pending,
      statusLabel: 'Menunggu',
    );
  }

  Widget? _settingsButton(AttendanceCaptureException error) {
    final target = error.settingsTarget;
    if (target == null) return null;
    return TextButton.icon(
      onPressed: () => _openSettings(target),
      icon: const Icon(Icons.settings_outlined, size: AppSizes.iconMd),
      label: Text(
        target == AttendanceSettingsTarget.location
            ? 'Buka Pengaturan Lokasi'
            : 'Buka Pengaturan Aplikasi',
      ),
    );
  }
}

enum _AttendanceStatus { notCheckedIn, checkedIn, checkedOut }

enum _AttendanceAction { checkIn, checkOut }

enum _CapturePhase { idle, locating, camera }
