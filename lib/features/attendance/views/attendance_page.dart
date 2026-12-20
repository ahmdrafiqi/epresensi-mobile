import 'package:e_presensimobile/features/attendance/data/attendance_capture_service.dart';
import 'package:e_presensimobile/features/attendance/data/attendance_service.dart';
import 'package:e_presensimobile/features/attendance/models/attendance_capture.dart';
import 'package:e_presensimobile/features/attendance/models/attendance_today.dart';
import 'package:e_presensimobile/features/auth/presentation/sign_in_again.dart';
import 'package:e_presensimobile/shared/data/api_client.dart';
import 'package:e_presensimobile/features/attendance/widgets/attendance_evidence_preview.dart';
import 'package:e_presensimobile/features/attendance/widgets/attendance_layout.dart';
import 'package:e_presensimobile/features/attendance/widgets/attendance_status_parts.dart';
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
  /// Employee number of the signed-in user; attendance is recorded under it.
  final String? nopek;
  final AttendanceService? attendanceService;
  final AttendanceCaptureService? captureService;

  /// Clock for the "Presensi hari ini" card; injectable for tests.
  final DateTime Function() now;

  const AttendancePage({
    super.key,
    this.nopek,
    this.attendanceService,
    this.captureService,
    this.now = DateTime.now,
  });

  @override
  State<AttendancePage> createState() => _AttendancePageState();
}

class _AttendancePageState extends State<AttendancePage> {
  late final AttendanceCaptureService _captureService;
  late final AttendanceService _attendanceService;

  /// Null until the server has answered.
  AttendanceToday? _today;
  DateTime? _loadedOn;
  ApiException? _todayError;
  bool _isLoadingToday = false;
  ApiException? _sendError;
  bool _isSending = false;

  _AttendanceAction? _pendingAction;
  AttendanceLocation? _location;
  AttendanceEvidence? _evidence;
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
    _attendanceService =
        widget.attendanceService ?? ApiAttendanceService(nopek: widget.nopek);
    _loadToday();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _refreshLocation() async {
    if (_isLocating || _isPreparingAttendance || _isSending) return;

    setState(() {
      _isLocating = true;
      _locationError = null;
    });

    try {
      final location = await _captureService.getCurrentLocation();
      if (!mounted) return;
      _requireWorkArea(location);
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
        // These also block confirming an earlier capture.
        if (_isBlockingLocation(error) && _pendingAction != null) {
          _pendingAction = null;
          _evidence = null;
        }
      });
    }
  }

  Future<void> _beginAttendanceCapture(_AttendanceAction action) async {
    if (_isPreparingAttendance || _isSending || _isLoadingToday) return;
    if (_isStatusFromAnotherDay && !await _loadToday()) return;
    if (!mounted || action != _nextAction) return;

    setState(() {
      _isPreparingAttendance = true;
      _locationError = null;
      _captureError = null;
      _sendError = null;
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

  static bool _isBlockingLocation(AttendanceCaptureException error) =>
      error.kind == AttendanceCaptureErrorKind.mockedLocation ||
      error.kind == AttendanceCaptureErrorKind.outsideWorkArea;

  /// Stops before the camera when the server would refuse this place.
  void _requireWorkArea(AttendanceLocation location) {
    final area = _today?.workArea;
    if (area == null || area.isExempt || _nextAction == null) return;
    final position = area.locate(location);
    if (!position.isOutside) return;
    throw AttendanceCaptureException(
      'Anda berada sekitar ${position.distanceLabel} dari lokasi kerja. Absen '
      'hanya bisa dalam jarak ${position.radiusMeters.round()} m.'
      '${location.accuracyMeters > 100 ? ' Lokasi GPS kurang akurat; coba '
                'lagi di area terbuka.' : ''}',
      kind: AttendanceCaptureErrorKind.outsideWorkArea,
    );
  }

  Future<AttendanceLocation?> _getLocationForAttendance() async {
    try {
      final location = await _captureService.getCurrentLocation();
      if (!mounted) return null;
      _requireWorkArea(location);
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

  // ---------------------------------------------------------------------------
  // Server
  // ---------------------------------------------------------------------------

  /// Loads what the server has recorded today. Returns whether it succeeded.
  Future<bool> _loadToday() async {
    if (_isLoadingToday) return false;
    setState(() {
      _isLoadingToday = true;
      _todayError = null;
    });
    try {
      final today = await _attendanceService.getToday();
      if (!mounted) return false;
      setState(() {
        _today = today;
        _loadedOn = widget.now();
        _isLoadingToday = false;
      });
      return true;
    } on ApiException catch (error) {
      if (!mounted) return false;
      setState(() {
        _today = null;
        _todayError = error;
        _isLoadingToday = false;
      });
      return false;
    }
  }

  Future<void> _refreshToday() async {
    if (_isPreparingAttendance || _isSending) return;
    await _loadToday();
  }

  /// The app can stay open overnight; yesterday's status must not decide
  /// today's action.
  bool get _isStatusFromAnotherDay {
    final loadedOn = _loadedOn;
    final now = widget.now();
    return loadedOn == null ||
        loadedOn.year != now.year ||
        loadedOn.month != now.month ||
        loadedOn.day != now.day;
  }

  Future<void> _confirmAttendance() async {
    final action = _pendingAction;
    final evidence = _evidence;
    if (evidence == null || action == null || _isSending) return;

    setState(() {
      _isSending = true;
      _sendError = null;
    });
    try {
      final today = action == _AttendanceAction.checkIn
          ? await _attendanceService.checkIn(evidence)
          : await _attendanceService.checkOut(evidence);
      if (!mounted) return;
      setState(() => _today = today);
      _finishSending(action);
    } on ApiException catch (error) {
      if (!mounted) return;
      if (error.kind == ApiErrorKind.signedOut) {
        setState(() {
          _sendError = error;
          _isSending = false;
        });
        return;
      }
      // The answer may have been lost after the record was saved. Ask the
      // server before showing a failure.
      await _loadToday();
      if (!mounted) return;
      if (_isRecorded(action)) {
        _finishSending(action);
      } else {
        setState(() {
          _sendError = error;
          _isSending = false;
        });
      }
    }
  }

  bool _isRecorded(_AttendanceAction action) => switch (action) {
    _AttendanceAction.checkIn => _today?.checkIn != null,
    _AttendanceAction.checkOut => _today?.checkOut != null,
  };

  void _finishSending(_AttendanceAction action) {
    setState(() {
      _pendingAction = null;
      _isSending = false;
    });
    HapticFeedback.mediumImpact();
    _showMessage('${_actionName(action)} berhasil dicatat di server.');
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

  _AttendanceAction? get _nextAction => switch (_dayStatus) {
    AttendanceDayStatus.notCheckedIn => _AttendanceAction.checkIn,
    AttendanceDayStatus.checkedIn => _AttendanceAction.checkOut,
    AttendanceDayStatus.checkedOut ||
    AttendanceDayStatus.loading ||
    AttendanceDayStatus.unavailable => null,
  };

  AttendanceDayStatus get _dayStatus {
    final today = _today;
    if (today == null) {
      return _isLoadingToday
          ? AttendanceDayStatus.loading
          : AttendanceDayStatus.unavailable;
    }
    return AttendanceDayStatus.of(today);
  }

  String _actionName(_AttendanceAction action) =>
      action == _AttendanceAction.checkIn ? 'Absen Masuk' : 'Absen Pulang';

  @override
  Widget build(BuildContext context) {
    final gutter = AttendanceLayout.gutter(context);
    final evidence = _evidence;

    final content = CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        AppPageHeader(
          title: 'Presensi',
          actions: const [
            Padding(
              padding: EdgeInsetsDirectional.only(end: AppSpacing.lg),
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
                  AppSpacing.sm,
                  gutter,
                  // Clears the floating navigation bar.
                  AppSpacing.xxl + MediaQuery.paddingOf(context).bottom,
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
    return RefreshIndicator(
      onRefresh: _refreshToday,
      edgeOffset: MediaQuery.paddingOf(context).top + kToolbarHeight,
      child: content,
    );
  }

  Widget _buildTodayCard() {
    final pending = _hasPendingEvidence ? _pendingAction : null;
    final next = _nextAction;
    final failed =
        _captureAction != null &&
        (_locationError != null || _captureError != null);

    final signedOut =
        (_todayError ?? _sendError)?.kind == ApiErrorKind.signedOut;

    final String label;
    final VoidCallback? onPressed;
    if (_isPreparingAttendance) {
      label = _phase == _CapturePhase.camera
          ? 'Membuka kamera…'
          : 'Mencari lokasi…';
      onPressed = null;
    } else if (_isSending) {
      label = 'Mengirim presensi…';
      onPressed = null;
    } else if (_isLoadingToday) {
      label = 'Memuat status…';
      onPressed = null;
    } else if (signedOut) {
      label = 'Login ulang';
      onPressed = () => signInAgain(context);
    } else if (_today == null) {
      label = 'Muat ulang status';
      onPressed = _loadToday;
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
      status: _dayStatus,
      statusError: _todayError?.message,
      checkInTime: _today?.checkIn,
      checkOutTime: _today?.checkOut,
      pendingEvidence: _hasPendingEvidence ? _evidence : null,
      primaryLabel: label,
      onPrimary: onPressed,
      isBusy: _isPreparingAttendance || _isSending || _isLoadingToday,
      onRetake:
          pending == null ||
              _isPreparingAttendance ||
              _isSending ||
              _today == null
          ? null
          : () => _beginAttendanceCapture(pending),
    );
  }

  Widget _buildStepsSection() {
    final action =
        _captureAction ??
        _nextAction ??
        (_dayStatus == AttendanceDayStatus.checkedOut
            ? _AttendanceAction.checkOut
            : _AttendanceAction.checkIn);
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
      onPressed: busy || _isPreparingAttendance || _isSending
          ? null
          : _refreshLocation,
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
        statusLabel: switch (error.kind) {
          AttendanceCaptureErrorKind.mockedLocation => 'Lokasi palsu',
          AttendanceCaptureErrorKind.outsideWorkArea => 'Di luar lokasi kerja',
          _ => 'Gagal',
        },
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
      final area = _today?.workArea;
      final position = area?.locate(location);
      return AttendanceStep(
        title: 'Lokasi GPS',
        state: AttendanceStepState.done,
        statusLabel: 'Selesai',
        details: [
          if (position != null)
            Text(
              position.isOutside && area!.isExempt
                  ? 'Di luar lokasi kerja (${position.distanceLabel}). '
                        'Diterima karena Anda sedang dinas.'
                  : 'Jarak ke lokasi kerja ${position.distanceLabel}',
              style: muted,
            ),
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

    final sendError = _sendError;

    if (_isSending) {
      return const AttendanceStep(
        title: 'Konfirmasi',
        state: AttendanceStepState.inProgress,
        statusLabel: 'Mengirim ke server…',
      );
    }
    if (sendError != null) {
      return AttendanceStep(
        title: 'Konfirmasi',
        state: AttendanceStepState.failed,
        statusLabel: 'Belum terkirim',
        details: [
          AttendanceInlineMessage(
            message: sendError.message,
            tone: AttendanceMessageTone.error,
          ),
        ],
      );
    }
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
        details: [Text('Presensi sudah dicatat di server.', style: muted)],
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

enum _AttendanceAction { checkIn, checkOut }

enum _CapturePhase { idle, locating, camera }
