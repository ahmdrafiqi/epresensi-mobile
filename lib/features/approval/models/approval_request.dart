import 'package:e_presensimobile/features/requests/models/leave_request.dart';

enum ApprovalStatus {
  pending('Menunggu'),
  approved('Disetujui'),
  rejected('Ditolak');

  final String label;

  const ApprovalStatus(this.label);
}

/// An employee's request as seen by the person who decides on it.
class ApprovalRequest {
  final int id;
  final String employeeName;
  final String nopek;
  final LeaveRequest request;
  final ApprovalStatus status;

  const ApprovalRequest({
    required this.id,
    required this.employeeName,
    required this.nopek,
    required this.request,
    required this.status,
  });
}
