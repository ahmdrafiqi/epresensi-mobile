/// Indonesian date/time helpers for the employee dashboard (device clock only).
class EmployeeTimeFormat {
  static const _days = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  static const _months = [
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

  /// e.g. "Sabtu, 6 Desember 2026".
  static String longDate(DateTime time) {
    return '${_days[time.weekday - 1]}, ${time.day} '
        '${_months[time.month - 1]} ${time.year}';
  }

  /// e.g. "08:42".
  static String clock(DateTime time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  /// Time-of-day greeting: pagi (<11), siang (<15), sore (<18), malam.
  static String greeting(DateTime time) {
    final hour = time.hour;
    if (hour >= 4 && hour < 11) return 'Selamat pagi,';
    if (hour >= 11 && hour < 15) return 'Selamat siang,';
    if (hour >= 15 && hour < 18) return 'Selamat sore,';
    return 'Selamat malam,';
  }
}
