import 'package:flutter/foundation.dart';

enum ApprovalStatus {
  pending('Menunggu'),
  approved('Disetujui'),
  rejected('Ditolak');

  final String label;

  const ApprovalStatus(this.label);
}

/// One of the user's own requests as the server knows it.
class SubmittedRequest {
  final int id;
  final LeaveRequest request;
  final ApprovalStatus status;

  /// Who decided, and what they wrote. Null while it waits.
  final String? reviewerName;
  final String? reviewNote;
  final String? attachmentName;

  const SubmittedRequest({
    required this.id,
    required this.request,
    required this.status,
    this.reviewerName,
    this.reviewNote,
    this.attachmentName,
  });

  bool isWaitingFor(LeaveRequest other) =>
      status == ApprovalStatus.pending && request == other;
}

/// A leave or permit request. Two requests with the same content are equal.
@immutable
class LeaveRequest {
  /// Values accepted by the server.
  static const annualLeave = 'Cuti Tahunan';
  static const sickPermit = 'Izin Sakit';
  static const specialPermit = 'Izin Khusus';

  final String type;

  /// First and last day, both included. Dates without a time.
  final DateTime from;
  final DateTime to;
  final String reason;

  const LeaveRequest({
    required this.type,
    required this.from,
    required this.to,
    required this.reason,
  });

  @override
  bool operator ==(Object other) =>
      other is LeaveRequest &&
      other.type == type &&
      other.from == from &&
      other.to == to &&
      other.reason == reason;

  @override
  int get hashCode => Object.hash(type, from, to, reason);
}
