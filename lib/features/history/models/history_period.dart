import 'package:e_presensimobile/shared/formatting/indonesian_date.dart';

/// Calendar periods for the Riwayat summary. Pure date math on the device
/// date; no attendance data is involved.
enum HistoryPeriod {
  week('Minggu', 'Minggu ini'),
  month('Bulan', 'Bulan ini'),
  year('Tahun', 'Tahun ini');

  const HistoryPeriod(this.label, this.currentLabel);

  /// Option label in the selector ("Minggu").
  final String label;

  /// Heading for the selected period ("Minggu ini").
  final String currentLabel;

  /// The calendar period containing [today]: Monday–Sunday, the whole month,
  /// or 1 January–31 December. Dates are local and time-free.
  HistoryDateRange rangeFor(DateTime today) {
    final day = DateTime(today.year, today.month, today.day);
    return switch (this) {
      // Day arithmetic through the constructor stays DST-safe.
      HistoryPeriod.week => HistoryDateRange(
        DateTime(
          day.year,
          day.month,
          day.day - (day.weekday - DateTime.monday),
        ),
        DateTime(
          day.year,
          day.month,
          day.day + (DateTime.sunday - day.weekday),
        ),
      ),
      HistoryPeriod.month => HistoryDateRange(
        DateTime(day.year, day.month),
        DateTime(day.year, day.month + 1, 0),
      ),
      HistoryPeriod.year => HistoryDateRange(
        DateTime(day.year),
        DateTime(day.year, 12, 31),
      ),
    };
  }
}

/// Inclusive date range.
class HistoryDateRange {
  final DateTime start;
  final DateTime end;

  const HistoryDateRange(this.start, this.end);

  /// Indonesian label, omitting repeated month/year:
  /// "1–31 Desember 2026", "30 November – 6 Desember 2026",
  /// "29 Desember 2025 – 4 Januari 2026".
  String format() {
    final endText =
        '${end.day} ${IndonesianDate.months[end.month - 1]} ${end.year}';
    if (start.year != end.year) {
      return '${start.day} ${IndonesianDate.months[start.month - 1]} ${start.year} – $endText';
    }
    if (start.month != end.month) {
      return '${start.day} ${IndonesianDate.months[start.month - 1]} – $endText';
    }
    if (start.day != end.day) return '${start.day}–$endText';
    return endText;
  }

  /// Screen-reader form: "1 sampai 31 Desember 2026".
  String formatSpoken() => format().replaceAll(RegExp(r'\s?–\s?'), ' sampai ');

  @override
  bool operator ==(Object other) =>
      other is HistoryDateRange && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => 'HistoryDateRange(${format()})';
}
