import 'dart:async';

import 'package:e_presensimobile/features/attendance/models/attendance_capture.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';

abstract interface class AttendanceCaptureService {
  Future<AttendanceLocation> getCurrentLocation();

  Future<String?> takePhoto();

  /// Opens the system location settings (GPS switch). Returns whether the
  /// settings screen could be opened.
  Future<bool> openLocationSettings();

  /// Opens this app's settings page, where permissions can be granted.
  Future<bool> openAppSettings();
}

class DeviceAttendanceCaptureService implements AttendanceCaptureService {
  final ImagePicker _imagePicker;

  DeviceAttendanceCaptureService({ImagePicker? imagePicker})
    : _imagePicker = imagePicker ?? ImagePicker();

  @override
  Future<AttendanceLocation> getCurrentLocation() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw const AttendanceCaptureException(
          'Aktifkan layanan lokasi perangkat untuk mengambil koordinat GPS.',
          kind: AttendanceCaptureErrorKind.locationServiceDisabled,
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        throw const AttendanceCaptureException(
          'Izin lokasi diperlukan untuk melanjutkan presensi.',
          kind: AttendanceCaptureErrorKind.locationPermissionDenied,
        );
      }
      if (permission == LocationPermission.deniedForever) {
        throw const AttendanceCaptureException(
          'Izin lokasi ditolak permanen. Aktifkan melalui Pengaturan aplikasi.',
          kind: AttendanceCaptureErrorKind.locationPermissionDeniedForever,
        );
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
      // Set by the OS: Android mock provider, iOS 15+ simulated location.
      if (position.isMocked) {
        throw const AttendanceCaptureException(
          'Presensi diblokir karena lokasi palsu terdeteksi. Matikan aplikasi '
          'pemalsu lokasi, tunggu sebentar, lalu coba lagi.',
          kind: AttendanceCaptureErrorKind.mockedLocation,
        );
      }
      return AttendanceLocation(
        latitude: position.latitude,
        longitude: position.longitude,
        accuracyMeters: position.accuracy,
        recordedAt: DateTime.now(),
      );
    } on AttendanceCaptureException {
      rethrow;
    } on TimeoutException {
      throw const AttendanceCaptureException(
        'Lokasi GPS belum ditemukan. Coba lagi di area terbuka.',
        kind: AttendanceCaptureErrorKind.locationTimeout,
      );
    } on LocationServiceDisabledException {
      throw const AttendanceCaptureException(
        'Layanan lokasi perangkat tidak aktif.',
        kind: AttendanceCaptureErrorKind.locationServiceDisabled,
      );
    } on PermissionDeniedException {
      throw const AttendanceCaptureException(
        'Izin lokasi diperlukan untuk melanjutkan presensi.',
        kind: AttendanceCaptureErrorKind.locationPermissionDenied,
      );
    } on PlatformException {
      throw const AttendanceCaptureException(
        'Lokasi tidak dapat diakses. Periksa izin dan pengaturan GPS.',
      );
    }
  }

  @override
  Future<String?> takePhoto() async {
    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.front,
        imageQuality: 85,
        // Sharp enough for a face, and far below the 5 MB upload limit.
        maxWidth: 1600,
        maxHeight: 1600,
      );
      return image?.path;
    } on PlatformException catch (error) {
      if (error.code == 'camera_access_denied') {
        // The OS does not ask again once camera access is refused, so the
        // only way forward is the app's settings page.
        throw const AttendanceCaptureException(
          'Izin kamera diperlukan untuk mengambil foto presensi.',
          kind: AttendanceCaptureErrorKind.cameraPermissionDenied,
        );
      }
      if (error.code == 'no_available_camera') {
        throw const AttendanceCaptureException(
          'Kamera tidak tersedia pada perangkat ini.',
          kind: AttendanceCaptureErrorKind.cameraUnavailable,
        );
      }
      throw const AttendanceCaptureException(
        'Kamera tidak dapat dibuka. Silakan coba lagi.',
      );
    }
  }

  @override
  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();

  @override
  Future<bool> openAppSettings() => Geolocator.openAppSettings();
}

/// Why a capture step failed, so the UI can offer the matching recovery.
enum AttendanceCaptureErrorKind {
  /// GPS / location services are switched off → open location settings.
  locationServiceDisabled,

  /// Location permission refused this time → retry (the OS asks again).
  locationPermissionDenied,

  /// Location permission permanently refused → open app settings.
  locationPermissionDeniedForever,

  /// No GPS fix within the time limit → retry.
  locationTimeout,

  /// The OS reports a fake (mocked) location → attendance is blocked.
  mockedLocation,

  /// Too far from the work location → attendance is refused there.
  outsideWorkArea,

  /// Camera access refused → open app settings.
  cameraPermissionDenied,

  /// The device has no usable camera.
  cameraUnavailable,

  /// Any other failure → retry.
  other,
}

enum AttendanceSettingsTarget { location, app }

class AttendanceCaptureException implements Exception {
  final String message;
  final AttendanceCaptureErrorKind kind;

  const AttendanceCaptureException(
    this.message, {
    this.kind = AttendanceCaptureErrorKind.other,
  });

  /// Settings screen that resolves this error, if any.
  AttendanceSettingsTarget? get settingsTarget => switch (kind) {
    AttendanceCaptureErrorKind.locationServiceDisabled =>
      AttendanceSettingsTarget.location,
    AttendanceCaptureErrorKind.locationPermissionDeniedForever ||
    AttendanceCaptureErrorKind.cameraPermissionDenied =>
      AttendanceSettingsTarget.app,
    _ => null,
  };

  @override
  String toString() => message;
}
