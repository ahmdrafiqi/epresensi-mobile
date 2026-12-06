import 'package:e_presensimobile/features/history/models/history_period.dart';
import 'package:flutter_test/flutter_test.dart';

HistoryDateRange _range(HistoryPeriod period, DateTime today) =>
    period.rangeFor(today);

void main() {
  group('week (Monday–Sunday)', () {
    test('Sunday belongs to the week that started the previous Monday', () {
      final range = _range(HistoryPeriod.week, DateTime(2026, 12, 6, 23, 59));
      expect(range.start, DateTime(2026, 11, 30));
      expect(range.end, DateTime(2026, 12, 6));
      expect(range.format(), '30 November – 6 Desember 2026');
    });

    test('Monday starts a new week', () {
      final range = _range(HistoryPeriod.week, DateTime(2026, 12, 7));
      expect(range.start, DateTime(2026, 12, 7));
      expect(range.end, DateTime(2026, 12, 13));
      expect(range.format(), '7–13 Desember 2026');
    });

    test('mid-week date keeps the same Monday–Sunday', () {
      final range = _range(HistoryPeriod.week, DateTime(2026, 12, 10, 8));
      expect(
        range,
        HistoryDateRange(DateTime(2026, 12, 7), DateTime(2026, 12, 13)),
      );
    });

    test('week spanning a month change', () {
      final range = _range(HistoryPeriod.week, DateTime(2026, 12, 2));
      expect(range.start, DateTime(2026, 11, 30));
      expect(range.end, DateTime(2026, 12, 6));
    });

    test('1 January: week spans the year change', () {
      // 1 January 2026 is a Thursday.
      final range = _range(HistoryPeriod.week, DateTime(2026, 1, 1));
      expect(range.start, DateTime(2025, 12, 29));
      expect(range.end, DateTime(2026, 1, 4));
      expect(range.format(), '29 Desember 2025 – 4 Januari 2026');
      expect(range.formatSpoken(), '29 Desember 2025 sampai 4 Januari 2026');
    });

    test('31 December: week spans into the next year', () {
      // 31 December 2026 is a Thursday.
      final range = _range(HistoryPeriod.week, DateTime(2026, 12, 31));
      expect(range.start, DateTime(2026, 12, 28));
      expect(range.end, DateTime(2027, 1, 3));
    });

    test('every day of a week maps to the same range', () {
      final expected = HistoryDateRange(
        DateTime(2026, 3, 23),
        DateTime(2026, 3, 29),
      );
      for (var day = 23; day <= 29; day++) {
        expect(_range(HistoryPeriod.week, DateTime(2026, 3, day)), expected);
      }
    });
  });

  group('month', () {
    test('whole calendar month', () {
      final range = _range(HistoryPeriod.month, DateTime(2026, 12, 6));
      expect(range.start, DateTime(2026, 12, 1));
      expect(range.end, DateTime(2026, 12, 31));
      expect(range.format(), '1–31 Desember 2026');
      expect(range.formatSpoken(), '1 sampai 31 Desember 2026');
    });

    test('month change: last and first day', () {
      expect(
        _range(HistoryPeriod.month, DateTime(2026, 11, 30)),
        HistoryDateRange(DateTime(2026, 11, 1), DateTime(2026, 11, 30)),
      );
      expect(
        _range(HistoryPeriod.month, DateTime(2026, 12, 1)),
        HistoryDateRange(DateTime(2026, 12, 1), DateTime(2026, 12, 31)),
      );
    });

    test('February in common and leap years', () {
      expect(
        _range(HistoryPeriod.month, DateTime(2026, 2, 10)).end,
        DateTime(2026, 2, 28),
      );
      expect(
        _range(HistoryPeriod.month, DateTime(2028, 2, 10)).format(),
        '1–29 Februari 2028',
      );
    });

    test('1 January', () {
      expect(
        _range(HistoryPeriod.month, DateTime(2027, 1, 1)).format(),
        '1–31 Januari 2027',
      );
    });
  });

  group('year', () {
    test('1 January to 31 December', () {
      final range = _range(HistoryPeriod.year, DateTime(2026, 12, 6));
      expect(range.start, DateTime(2026, 1, 1));
      expect(range.end, DateTime(2026, 12, 31));
      expect(range.format(), '1 Januari – 31 Desember 2026');
    });

    test('year change: 31 December and 1 January', () {
      expect(_range(HistoryPeriod.year, DateTime(2026, 12, 31)).end.year, 2026);
      expect(
        _range(HistoryPeriod.year, DateTime(2027, 1, 1)),
        HistoryDateRange(DateTime(2027, 1, 1), DateTime(2027, 12, 31)),
      );
    });
  });

  test('labels', () {
    expect(HistoryPeriod.values.map((p) => p.label), [
      'Minggu',
      'Bulan',
      'Tahun',
    ]);
    expect(HistoryPeriod.values.map((p) => p.currentLabel), [
      'Minggu ini',
      'Bulan ini',
      'Tahun ini',
    ]);
  });

  test('single-day range format', () {
    final day = DateTime(2026, 12, 6);
    expect(HistoryDateRange(day, day).format(), '6 Desember 2026');
  });
}
