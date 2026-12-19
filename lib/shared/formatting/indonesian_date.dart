/// Indonesian calendar names and date labels, shared by the pages. Pure formatting; no locale data or `intl` dependency.
abstract final class IndonesianDate {
  static const months = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  /// Indexed by `DateTime.weekday - 1` (Monday first).
  static const weekdays = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  /// "7 Desember 2026".
  static String date(DateTime date) =>
      '${date.day} ${months[date.month - 1]} ${date.year}';

  /// "7 Desember 2026" or "7 Desember 2026 – 9 Desember 2026".
  static String range(DateTime from, DateTime to) =>
      from == to ? date(from) : '${date(from)} – ${date(to)}';

  /// "Senin, 7 Desember 2026".
  static String dateWithWeekday(DateTime value) =>
      '${weekdays[value.weekday - 1]}, ${date(value)}';
}
