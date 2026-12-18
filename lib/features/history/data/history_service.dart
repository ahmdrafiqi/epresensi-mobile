import 'package:e_presensimobile/features/history/models/attendance_history.dart';
import 'package:e_presensimobile/features/history/models/history_period.dart';
import 'package:e_presensimobile/shared/data/api_client.dart';
import 'package:e_presensimobile/shared/data/server_time.dart';

/// The user's own attendance history. Failures are [ApiException]s.
abstract interface class HistoryService {
  Future<AttendanceHistory> getHistory(HistoryDateRange range);
}

/// Uses `GET /attendance/history`, specified in docs/KEBUTUHAN_API_BACKEND.md
/// (D1). It is not on the server yet; until then the history cannot be
/// loaded. `GET /absensi` holds the same data but is open to admins only.
class ApiHistoryService implements HistoryService {
  final ApiClient _api;

  ApiHistoryService({ApiClient? api}) : _api = api ?? ApiClient();

  @override
  Future<AttendanceHistory> getHistory(HistoryDateRange range) async {
    final payload = await _api.get(
      '/attendance/history',
      query: {'start_date': _date(range.start), 'end_date': _date(range.end)},
    );
    if (payload case {
      'data': {
        'summary': final Map<String, dynamic> summary,
        'days': final List days,
      },
    }) {
      return AttendanceHistory(
        summary: HistorySummary(
          present: _count(summary['present']),
          onTime: _count(summary['on_time']),
          late: _count(summary['late']),
          permit: _count(summary['permit']),
          leave: _count(summary['leave']),
          absent: _count(summary['absent']),
        ),
        days: [for (final row in days) _day(row)]
          ..sort((a, b) => b.date.compareTo(a.date)),
      );
    }
    throw const ApiException.unreadable();
  }

  static HistoryDay _day(Object? row) {
    if (row is! Map<String, dynamic>) throw const ApiException.unreadable();
    final date = DateTime.tryParse(row['date']?.toString() ?? '');
    if (date == null) throw const ApiException.unreadable();
    final status = HistoryStatus.parse(row['status']);
    final label = row['status_label']?.toString().trim() ?? '';
    return HistoryDay(
      date: DateTime(date.year, date.month, date.day),
      status: status,
      label: label.isEmpty ? status.label : label,
      checkIn: parseServerTime(row['check_in_at']),
      checkOut: parseServerTime(row['check_out_at']),
    );
  }

  static int? _count(Object? value) => value is int ? value : null;

  static String _date(DateTime date) {
    String two(int value) => value.toString().padLeft(2, '0');
    return '${date.year}-${two(date.month)}-${two(date.day)}';
  }
}
