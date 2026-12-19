import 'package:e_presensimobile/features/requests/models/leave_request.dart';
import 'package:e_presensimobile/shared/data/api_client.dart';

/// Leave and permit requests on the server. Failures are [ApiException]s.
abstract interface class LeaveRequestService {
  /// The user's own requests, decided or not, newest first.
  Future<List<SubmittedRequest>> getMine();

  Future<void> submit(LeaveRequest request, {ApiFile? attachment});
}

/// Uses `GET /leave-requests` and `POST /absensi/approval-requests`.
class ApiLeaveRequestService implements LeaveRequestService {
  static const _submitPath = '/absensi/approval-requests';

  /// Form field of the attachment.
  static const attachmentField = 'attachment';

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
  Future<List<SubmittedRequest>> getMine() async {
    _employeeNumber;
    final payload = await _api.get(
      '/leave-requests',
      query: {'per_page': '50'},
    );
    final rows = payload is Map<String, dynamic> ? payload['data'] : null;
    if (rows is! List) throw const ApiException.unreadable();
    return [for (final row in rows) _fromRow(row)];
  }

  @override
  Future<void> submit(LeaveRequest request, {ApiFile? attachment}) async {
    final employee = _employeeNumber;
    // The server accepts duplicates, e.g. a retry after a lost answer.
    if ((await getMine()).any((item) => item.isWaitingFor(request))) {
      throw const ApiException(
        'Pengajuan yang sama sudah menunggu persetujuan.',
        kind: ApiErrorKind.refused,
      );
    }
    final fields = {
      'nopek': employee,
      'type': request.type,
      'date_from': _date(request.from),
      'date_to': _date(request.to),
      'reason': request.reason,
    };
    if (attachment == null) {
      await _api.post(_submitPath, fields);
    } else {
      await _api.postForm(_submitPath, fields: fields, file: attachment);
    }
  }

  static SubmittedRequest _fromRow(Object? row) {
    if (row is! Map<String, dynamic>) throw const ApiException.unreadable();
    final status = switch (row['status']) {
      'menunggu' => ApprovalStatus.pending,
      'disetujui' => ApprovalStatus.approved,
      'ditolak' => ApprovalStatus.rejected,
      _ => null,
    };
    final id = row['id'];
    if (status == null || id is! int) throw const ApiException.unreadable();
    return SubmittedRequest(
      id: id,
      request: leaveRequestFromRow({
        'type': row['type_label'],
        'date_from': row['start_date'],
        'date_to': row['end_date'],
        'reason': row['reason'],
      }),
      status: status,
      reviewerName: textOrNull(row['reviewer_name']),
      reviewNote: textOrNull(row['review_note']),
      attachmentName: textOrNull(row['attachment_name']),
    );
  }

  static String _date(DateTime date) {
    String two(int value) => value.toString().padLeft(2, '0');
    return '${date.year}-${two(date.month)}-${two(date.day)}';
  }
}

String? textOrNull(Object? value) {
  final text = value?.toString().trim() ?? '';
  return text.isEmpty ? null : text;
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
