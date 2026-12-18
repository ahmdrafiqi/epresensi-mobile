import 'package:flutter/foundation.dart';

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
