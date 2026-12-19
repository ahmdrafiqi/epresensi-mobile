import 'package:e_presensimobile/features/approval/models/approval_request.dart';
import 'package:e_presensimobile/features/requests/data/leave_request_service.dart';
import 'package:e_presensimobile/shared/data/api_client.dart';

/// Decisions on leave and permit requests. Failures are [ApiException]s.
abstract interface class ApprovalService {
  /// Every request, decided or not.
  Future<List<ApprovalRequest>> getAll();

  Future<void> decide(int id, {required bool approve, String note = ''});
}

/// Uses `GET /absensi/history` (open to both manager and pengawas, unlike
/// `/absensi/approval-requests`) and `POST /absensi/approve|reject/{id}`.
class ApiApprovalService implements ApprovalService {
  final ApiClient _api;

  static final _quotaTooSmall = RegExp(
    r'^Kuota (cuti tahunan|izin) tidak cukup\. Tersisa: -?\d+ hari\.$',
  );

  ApiApprovalService({ApiClient? api}) : _api = api ?? ApiClient();

  @override
  Future<List<ApprovalRequest>> getAll() async {
    final payload = await _api.get('/absensi/history');
    if (payload is! List) throw const ApiException.unreadable();
    return [
      for (final row in payload)
        if (row is Map<String, dynamic>) _fromRow(row),
    ];
  }

  @override
  Future<void> decide(int id, {required bool approve, String note = ''}) async {
    try {
      await _api.post('/absensi/${approve ? 'approve' : 'reject'}/$id', {
        'reviewer_notes': note.isEmpty ? null : note,
      });
    } on ApiException catch (error) {
      // The server answers 500 when the quota is too small. That is a normal
      // refusal (nothing is saved) and the reason matters here. Only the exact
      // sentence is shown; other details are technical.
      final detail = error.serverDetail;
      if (detail != null && _quotaTooSmall.hasMatch(detail)) {
        throw ApiException(detail, kind: ApiErrorKind.refused);
      }
      rethrow;
    }
  }

  static ApprovalRequest _fromRow(Map<String, dynamic> row) {
    final id = int.tryParse(row['id']?.toString() ?? '');
    final status = switch (row['status']) {
      'Pending' => ApprovalStatus.pending,
      'Approved' => ApprovalStatus.approved,
      'Rejected' => ApprovalStatus.rejected,
      _ => null,
    };
    if (id == null || status == null) throw const ApiException.unreadable();
    return ApprovalRequest(
      id: id,
      employeeName: row['employee']?.toString() ?? '',
      nopek: row['nopek']?.toString() ?? '',
      request: leaveRequestFromRow(row),
      status: status,
      attachmentName: textOrNull(row['attachment_name']),
    );
  }
}
