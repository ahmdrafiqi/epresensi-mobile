/// Attendance of one period, as calculated by the server.
class AttendanceHistory {
  final HistorySummary summary;

  /// Newest first.
  final List<HistoryDay> days;

  const AttendanceHistory({required this.summary, required this.days});
}

/// Numbers of days. Null when the server does not calculate a number.
class HistorySummary {
  final int? present;
  final int? onTime;
  final int? late;
  final int? permit;
  final int? leave;
  final int? absent;

  const HistorySummary({
    this.present,
    this.onTime,
    this.late,
    this.permit,
    this.leave,
    this.absent,
  });
}

enum HistoryStatus {
  onTime('tepat_waktu', 'Tepat Waktu'),
  late('terlambat', 'Terlambat'),
  permit('izin', 'Izin'),
  leave('cuti', 'Cuti'),
  absent('tanpa_keterangan', 'Tanpa Keterangan'),
  other('lainnya', 'Lainnya');

  /// Value used by the API.
  final String value;
  final String label;

  const HistoryStatus(this.value, this.label);

  /// Unknown values become [other]; their server label is still shown.
  static HistoryStatus parse(Object? value) =>
      values.firstWhere((status) => status.value == value, orElse: () => other);
}

class HistoryDay {
  final DateTime date;
  final HistoryStatus status;

  /// Text to show, which may be more precise than [status]
  /// ("Terlambat (10m), Pulang Cepat").
  final String label;

  /// Local times.
  final DateTime? checkIn;
  final DateTime? checkOut;

  const HistoryDay({
    required this.date,
    required this.status,
    required this.label,
    this.checkIn,
    this.checkOut,
  });
}
