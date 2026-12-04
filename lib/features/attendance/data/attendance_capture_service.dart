import 'dart:async';

import 'package:e_presensimobile/features/attendance/models/attendance_capture.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';

abstract interface class AttendanceCaptureService {
  Future<AttendanceLocation> getCurrentLocation();

  Future<String?> takePhoto();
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
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        throw const AttendanceCaptureException(
          'Izin lokasi diperlukan untuk melanjutkan presensi.',
        );
      }
      if (permission == LocationPermission.deniedForever) {
        throw const AttendanceCaptureException(
          'Izin lokasi ditolak permanen. Aktifkan melalui Pengaturan aplikasi.',
        );
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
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
      );
    } on LocationServiceDisabledException {
      throw const AttendanceCaptureException(
        'Layanan lokasi perangkat tidak aktif.',
      );
    } on PermissionDeniedException {
      throw const AttendanceCaptureException(
        'Izin lokasi diperlukan untuk melanjutkan presensi.',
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
      );
      return image?.path;
    } on PlatformException catch (error) {
      if (error.code == 'camera_access_denied') {
        throw const AttendanceCaptureException(
          'Izin kamera diperlukan untuk mengambil foto presensi.',
        );
      }
      if (error.code == 'no_available_camera') {
        throw const AttendanceCaptureException(
          'Kamera tidak tersedia pada perangkat ini.',
        );
      }
      throw const AttendanceCaptureException(
        'Kamera tidak dapat dibuka. Silakan coba lagi.',
      );
    }
  }
}

class AttendanceCaptureException implements Exception {
  final String message;

  const AttendanceCaptureException(this.message);

  @override
  String toString() => message;
}
