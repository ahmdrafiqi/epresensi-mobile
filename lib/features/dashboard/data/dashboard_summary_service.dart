import 'package:e_presensimobile/shared/data/api_client.dart';
import 'package:e_presensimobile/shared/data/server_time.dart';

/// Numbers for "Ringkasan Kehadiran". Null: the server does not know it (yet).
class DashboardSummary {
  /// Percentage, 0–100.
  final num? attendanceRatio;
  final int? annualLeaveRemaining;
  final DateTime? lastAttendance;

  const DashboardSummary({
    this.attendanceRatio,
    this.annualLeaveRemaining,
    this.lastAttendance,
  });
}

/// The user's own summary. Failures are [ApiException]s.
abstract interface class DashboardSummaryService {
  Future<DashboardSummary> getSummary();
}

/// Uses `GET /dashboard/summary`, see docs/KEBUTUHAN_API_BACKEND.md (E1).
class ApiDashboardSummaryService implements DashboardSummaryService {
  final ApiClient _api;

  ApiDashboardSummaryService({ApiClient? api}) : _api = api ?? ApiClient();

  @override
  Future<DashboardSummary> getSummary() async {
    final payload = await _api.get('/dashboard/summary');
    final data = payload is Map<String, dynamic> ? payload['data'] : null;
    if (data is! Map<String, dynamic>) throw const ApiException.unreadable();
    final ratio = data['attendance_ratio'];
    final leave = data['annual_leave_remaining'];
    return DashboardSummary(
      attendanceRatio: ratio is num ? ratio : null,
      annualLeaveRemaining: leave is int ? leave : null,
      lastAttendance: parseServerTime(data['last_attendance_at']),
    );
  }
}
