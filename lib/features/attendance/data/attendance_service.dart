import 'package:e_presensimobile/features/attendance/models/attendance_today.dart';
import 'package:e_presensimobile/shared/data/api_client.dart';
import 'package:e_presensimobile/shared/data/server_time.dart';

/// Attendance records on the server. Failures are [ApiException]s.
abstract interface class AttendanceService {
  Future<AttendanceToday> getToday();

  Future<AttendanceToday> checkIn();

  Future<AttendanceToday> checkOut();
}

/// Uses `GET /attendance/today`, `POST /clockin` and `POST /clockout`.
///
/// `attendance/today` is specified in docs/KEBUTUHAN_API_BACKEND.md (C1) and
/// not on the server yet; until then the status cannot be loaded.
///
/// Clock-in and clock-out store only the employee number and the time, so
/// photo and location are not sent. Beware: the server records a second
/// `/clockin` on the same day as a check-out, so [checkIn] looks for an
/// existing record first.
class ApiAttendanceService implements AttendanceService {
  /// The server stores and reads times as WIB, without a time zone.
  static const _serverOffset = Duration(hours: 7);

  final String? nopek;
  final ApiClient _api;
  final DateTime Function() now;

  ApiAttendanceService({
    required this.nopek,
    ApiClient? api,
    this.now = DateTime.now,
  }) : _api = api ?? ApiClient();

  String get _employeeNumber {
    final value = nopek;
    if (value == null || value.isEmpty) {
      throw const ApiException(
        'Akun ini belum memiliki NOPEK, jadi presensi tidak dapat dikirim. '
        'Hubungi administrator.',
        kind: ApiErrorKind.refused,
      );
    }
    return value;
  }

  @override
  Future<AttendanceToday> getToday() async {
    // Without it the attendance could not be sent afterwards.
    _employeeNumber;
    final data = _data(await _api.get('/attendance/today'));
    return AttendanceToday(
      checkIn: parseServerTime(data['check_in_at']),
      checkOut: parseServerTime(data['check_out_at']),
    );
  }

  @override
  Future<AttendanceToday> checkIn() async {
    final today = await getToday();
    return today.checkIn == null ? _submit('/clockin') : today;
  }

  @override
  Future<AttendanceToday> checkOut() => _submit('/clockout');

  Future<AttendanceToday> _submit(String path) async {
    final employee = _employeeNumber;
    final serverNow = _serverTime(now());
    final data = _data(
      await _api.post(path, {
        'nip': employee,
        'absent_date': _date(serverNow),
        'absent_time': _time(serverNow),
        'device_id': 'E-Presensi Mobile',
      }),
    );
    final checkIn = parseServerTime(data['clock_in_time']);
    if (checkIn == null) throw const ApiException.unreadable();
    return AttendanceToday(
      checkIn: checkIn,
      checkOut: parseServerTime(data['clock_out_time']),
    );
  }

  static Map<String, dynamic> _data(Object? payload) {
    final data = payload is Map<String, dynamic> ? payload['data'] : null;
    if (data is! Map<String, dynamic>) throw const ApiException.unreadable();
    return data;
  }

  /// WIB wall-clock time, carried in a UTC value.
  static DateTime _serverTime(DateTime time) => time.toUtc().add(_serverOffset);

  static String _two(int value) => value.toString().padLeft(2, '0');

  static String _date(DateTime time) =>
      '${time.year}-${_two(time.month)}-${_two(time.day)}';

  static String _time(DateTime time) =>
      '${_two(time.hour)}:${_two(time.minute)}:${_two(time.second)}';
}
