import 'package:e_presensimobile/features/requests/models/leave_request.dart';
import 'package:e_presensimobile/shared/data/api_client.dart';

/// Leave and permit requests on the server. Failures are [ApiException]s.
abstract interface class LeaveRequestService {
  /// The user's requests that still wait for a decision.
  Future<List<LeaveRequest>> getPending();

  Future<void> submit(LeaveRequest request);
}

/// Uses `GET` and `POST /absensi/approval-requests`.
///
/// The server lists waiting requests only, for all employees; other people's
/// entries are dropped here. It has no field for attachments.
class ApiLeaveRequestService implements LeaveRequestService {
  static const _path = '/absensi/approval-requests';

  final String? nopek;
  final ApiClient _api;

  ApiLeaveRequestService({required this.nopek, ApiClient? api})
    : _api = api ?? ApiClient();

  String get _employeeNumber {
    final value = nopek;
    if (value == null || value.isEmpty) {
      throw const ApiException(
        'Akun ini belum memiliki NOPEK, jadi pengajuan tidak dapat dikirim. '
        'Hubungi administrator.',
        kind: ApiErrorKind.refused,
      );
    }
    return value;
  }

  @override
  Future<List<LeaveRequest>> getPending() async {
    final employee = _employeeNumber;
    final payload = await _api.get(_path);
    if (payload is! List) throw const ApiException.unreadable();
    return [
      for (final row in payload)
        if (row is Map<String, dynamic> && row['nopek']?.toString() == employee)
          leaveRequestFromRow(row),
    ];
  }

  @override
  Future<void> submit(LeaveRequest request) async {
    final employee = _employeeNumber;
    // The server accepts duplicates, e.g. a retry after a lost answer.
    if ((await getPending()).contains(request)) {
      throw const ApiException(
        'Pengajuan yang sama sudah menunggu persetujuan.',
        kind: ApiErrorKind.refused,
      );
    }
    await _api.post(_path, {
      'nopek': employee,
      'type': request.type,
      'date_from': _date(request.from),
      'date_to': _date(request.to),
      'reason': request.reason,
    });
  }

  static String _date(DateTime date) {
    String two(int value) => value.toString().padLeft(2, '0');
    return '${date.year}-${two(date.month)}-${two(date.day)}';
  }
}

/// Reads one row of the request lists. Throws an [ApiException] when the
/// dates are missing.
LeaveRequest leaveRequestFromRow(Map<String, dynamic> row) {
  final from = DateTime.tryParse(row['date_from']?.toString() ?? '');
  final to = DateTime.tryParse(row['date_to']?.toString() ?? '');
  if (from == null || to == null) throw const ApiException.unreadable();
  return LeaveRequest(
    type: row['type']?.toString() ?? '',
    from: from,
    to: to,
    reason: row['reason']?.toString() ?? '',
  );
}
