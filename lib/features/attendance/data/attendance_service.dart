import 'package:e_presensimobile/features/attendance/models/attendance_capture.dart';
import 'package:e_presensimobile/features/attendance/models/attendance_today.dart';
import 'package:e_presensimobile/features/attendance/models/work_area.dart';
import 'package:e_presensimobile/shared/data/api_client.dart';
import 'package:e_presensimobile/shared/data/server_time.dart';

/// Attendance records on the server. Failures are [ApiException]s.
abstract interface class AttendanceService {
  Future<AttendanceToday> getToday();

  Future<AttendanceToday> checkIn(AttendanceEvidence evidence);

  Future<AttendanceToday> checkOut(AttendanceEvidence evidence);
}

/// Uses `GET /attendance/today`, `POST /attendance/check-in` and
/// `POST /attendance/check-out`, see docs/KEBUTUHAN_API_BACKEND.md (C).
///
/// The server takes the employee from the token and the time from its own
/// clock. It refuses a second check-in or check-out.
class ApiAttendanceService implements AttendanceService {
  final String? nopek;
  final ApiClient _api;

  ApiAttendanceService({required this.nopek, ApiClient? api})
    : _api = api ?? ApiClient();

  void _requireEmployeeNumber() {
    if (nopek?.isNotEmpty ?? false) return;
    throw const ApiException(
      'Akun ini belum memiliki NOPEK, jadi presensi tidak dapat dikirim. '
      'Hubungi administrator.',
      kind: ApiErrorKind.refused,
    );
  }

  @override
  Future<AttendanceToday> getToday() async {
    // Without it the attendance could not be sent afterwards.
    _requireEmployeeNumber();
    return _today(await _api.get('/attendance/today'));
  }

  @override
  Future<AttendanceToday> checkIn(AttendanceEvidence evidence) =>
      _submit('/attendance/check-in', evidence);

  @override
  Future<AttendanceToday> checkOut(AttendanceEvidence evidence) =>
      _submit('/attendance/check-out', evidence);

  Future<AttendanceToday> _submit(
    String path,
    AttendanceEvidence evidence,
  ) async {
    _requireEmployeeNumber();
    final location = evidence.location;
    return _today(
      await _api.postForm(
        path,
        fields: {
          'latitude': '${location.latitude}',
          'longitude': '${location.longitude}',
          'accuracy': '${location.accuracyMeters}',
          'location_recorded_at': _iso(location.recordedAt),
          // A mocked location is blocked before the photo is taken, so there
          // is never evidence with one.
          'is_mocked': '0',
          'photo_taken_at': _iso(evidence.photoTakenAt),
          'device_id': 'E-Presensi Mobile',
        },
        file: ApiFile(
          field: 'photo',
          name: 'presensi.jpg',
          path: evidence.photoPath,
        ),
      ),
    );
  }

  static AttendanceToday _today(Object? payload) {
    final data = payload is Map<String, dynamic> ? payload['data'] : null;
    if (data is! Map<String, dynamic>) throw const ApiException.unreadable();
    return AttendanceToday(
      checkIn: parseServerTime(data['check_in_at']),
      checkOut: parseServerTime(data['check_out_at']),
      workArea: WorkArea.tryParse(data['work_area']),
    );
  }

  /// With a time zone ("…Z"), so the server does not have to guess it.
  static String _iso(DateTime time) => time.toUtc().toIso8601String();
}
