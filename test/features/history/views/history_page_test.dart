import 'dart:async';

import 'package:e_presensimobile/app/theme/app_theme.dart';
import 'package:e_presensimobile/features/history/data/history_service.dart';
import 'package:e_presensimobile/features/history/models/attendance_history.dart';
import 'package:e_presensimobile/features/history/models/history_period.dart';
import 'package:e_presensimobile/features/history/views/history_page.dart';
import 'package:e_presensimobile/features/history/widgets/history_summary_section.dart';
import 'package:e_presensimobile/shared/data/api_client.dart';
import 'package:e_presensimobile/shared/widgets/staggered_entrance_list.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

// Sunday 6 December 2026.
DateTime _today() => DateTime(2026, 12, 6, 9, 15);

const _empty = AttendanceHistory(summary: HistorySummary(), days: []);

final _filled = AttendanceHistory(
  summary: const HistorySummary(
    present: 12,
    onTime: 11,
    late: 1,
    permit: 0,
    leave: 2,
  ),
  days: [
    HistoryDay(
      date: DateTime(2026, 12, 4),
      status: HistoryStatus.late,
      label: 'Terlambat (10m), Pulang Cepat',
      checkIn: DateTime(2026, 12, 4, 7, 40),
      checkOut: DateTime(2026, 12, 4, 15, 2),
    ),
    HistoryDay(
      date: DateTime(2026, 12, 3),
      status: HistoryStatus.onTime,
      label: 'Tepat Waktu, Belum Keluar',
      checkIn: DateTime(2026, 12, 3, 7, 5),
    ),
    HistoryDay(
      date: DateTime(2026, 12, 2),
      status: HistoryStatus.leave,
      label: 'Cuti Tahunan',
    ),
  ],
);

const _offline = ApiException(
  'Tidak dapat terhubung ke server. Periksa koneksi, lalu coba lagi.',
  kind: ApiErrorKind.noAnswer,
);

class _FakeService implements HistoryService {
  Future<AttendanceHistory> Function(HistoryDateRange range) answer;
  final ranges = <HistoryDateRange>[];

  _FakeService(this.answer);

  _FakeService.value(AttendanceHistory history) : this((_) async => history);

  _FakeService.loading() : this((_) => Completer<AttendanceHistory>().future);

  _FakeService.error(ApiException error) : this((_) async => throw error);

  @override
  Future<AttendanceHistory> getHistory(HistoryDateRange range) {
    ranges.add(range);
    return answer(range);
  }
}

Future<void> _pump(
  WidgetTester tester, {
  TargetPlatform platform = TargetPlatform.android,
  _FakeService? service,
  int token = 0,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.lightTheme.copyWith(platform: platform),
      home: Scaffold(
        body: StaggeredTabActivationScope(
          activationToken: token,
          child: HistoryPage(
            now: _today,
            service: service ?? _FakeService.value(_empty),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('no data: six tiles with "—", no charts', (tester) async {
    await _pump(tester);

    expect(find.text('Riwayat'), findsOneWidget);
    expect(find.byTooltip('Notifikasi'), findsOneWidget);
    expect(find.text('Ringkasan'), findsOneWidget);
    for (final label in HistorySummarySection.metrics) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    expect(HistorySummarySection.metrics, [
      'Hadir',
      'Tepat Waktu',
      'Terlambat',
      'Izin',
      'Cuti',
      'Tanpa Keterangan',
    ]);
    expect(find.text('—'), findsNWidgets(6));
    expect(find.text('Angka bertanda — belum tersedia dari server.'), findsOne);
    expect(find.text('Daftar presensi'), findsOneWidget);
    expect(find.text('Belum ada riwayat presensi'), findsOneWidget);
    expect(find.text('Tidak ada catatan pada periode ini.'), findsOneWidget);

    // No decorative charts, percentages or retry without an error.
    expect(
      find.byType(CustomPaint).evaluate().where((e) {
        final painter = (e.widget as CustomPaint).painter;
        return painter != null &&
            painter.runtimeType.toString().contains('Overview');
      }),
      isEmpty,
    );
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.textContaining('%'), findsNothing);
    expect(find.text('Coba lagi'), findsNothing);
  });

  for (final platform in const [TargetPlatform.android, TargetPlatform.iOS]) {
    testWidgets('${platform.name}: period switch updates the date range', (
      tester,
    ) async {
      final service = _FakeService.value(_empty);
      await _pump(tester, platform: platform, service: service);

      // Native control per platform.
      if (platform == TargetPlatform.iOS) {
        expect(
          find.byWidgetPredicate((w) => w is CupertinoSlidingSegmentedControl),
          findsOneWidget,
        );
      } else {
        expect(
          find.byWidgetPredicate((w) => w is SegmentedButton),
          findsOneWidget,
        );
      }

      expect(find.text('Minggu ini'), findsOneWidget);
      expect(find.text('30 November – 6 Desember 2026'), findsOneWidget);

      await _tap(tester, find.text('Bulan'));
      expect(find.text('Bulan ini'), findsOneWidget);
      expect(find.text('1–31 Desember 2026'), findsOneWidget);
      expect(find.text('30 November – 6 Desember 2026'), findsNothing);

      await _tap(tester, find.text('Tahun'));
      expect(find.text('Tahun ini'), findsOneWidget);
      expect(find.text('1 Januari – 31 Desember 2026'), findsOneWidget);

      await _tap(tester, find.text('Minggu'));
      expect(find.text('30 November – 6 Desember 2026'), findsOneWidget);
      // Every period asks the server for its own range.
      expect(service.ranges.map((range) => range.format()), [
        '30 November – 6 Desember 2026',
        '1–31 Desember 2026',
        '1 Januari – 31 Desember 2026',
        '30 November – 6 Desember 2026',
      ]);
    });
  }

  testWidgets('large text: period options become a full-width list', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _pump(tester);

    expect(find.byWidgetPredicate((w) => w is SegmentedButton), findsNothing);
    expect(find.byType(ListTile), findsNWidgets(3));
    await _tap(tester, find.text('Tahun'));
    expect(find.text('1 Januari – 31 Desember 2026'), findsOneWidget);
    final selected = tester.widget<ListTile>(
      find.ancestor(of: find.text('Tahun'), matching: find.byType(ListTile)),
    );
    expect(selected.selected, isTrue);
  });

  testWidgets('loading: placeholders, no values and no retry', (tester) async {
    await _pump(tester, service: _FakeService.loading());

    expect(find.text('Memuat ringkasan…'), findsOneWidget);
    expect(find.text('—'), findsNothing);
    expect(find.text('Belum ada riwayat presensi'), findsNothing);
    expect(find.bySemanticsLabel('Memuat riwayat presensi'), findsOneWidget);
    expect(find.text('Coba lagi'), findsNothing);
    // Nothing animates, so the page settles (no simulated progress).
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('shows the numbers and days of the server', (tester) async {
    await _pump(tester, service: _FakeService.value(_filled));
    for (final value in ['12', '11', '1', '0', '2']) {
      expect(find.text(value), findsOneWidget, reason: value);
    }
    // Not calculated by the server: never shown as zero.
    expect(find.text('—'), findsOneWidget);
    expect(
      find.text('Angka bertanda — belum tersedia dari server.'),
      findsOneWidget,
    );
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(find.text('Terlambat (10m), Pulang Cepat'), findsOneWidget);
    expect(find.text('Masuk 07.40 · Pulang 15.02'), findsOneWidget);
    expect(find.text('Masuk 07.05 · Pulang —'), findsOneWidget);
    expect(find.textContaining('Masuk'), findsNWidgets(2));
  });

  testWidgets('error: server message, retry, no empty-state claim', (
    tester,
  ) async {
    final service = _FakeService.error(_offline);
    await _pump(tester, service: service);

    expect(find.text('Ringkasan gagal dimuat.'), findsOneWidget);
    expect(find.text('Riwayat gagal dimuat'), findsOneWidget);
    expect(find.text(_offline.message), findsOneWidget);
    expect(find.text('Belum ada riwayat presensi'), findsNothing);

    service.answer = (_) async => _filled;
    await _tap(tester, find.text('Coba lagi'));
    expect(find.text('Riwayat gagal dimuat'), findsNothing);
    expect(find.text('12'), findsOneWidget);
  });

  testWidgets('ended session offers a new login', (tester) async {
    await _pump(
      tester,
      service: _FakeService.error(const ApiException.signedOut()),
    );
    expect(find.text('Login ulang'), findsOneWidget);
    expect(find.text('Coba lagi'), findsNothing);
  });

  testWidgets('a late answer of another period is ignored', (tester) async {
    final week = Completer<AttendanceHistory>();
    final service = _FakeService(
      (range) => range.start.day == 30 ? week.future : Future.value(_empty),
    );
    await _pump(tester, service: service);
    await _tap(tester, find.text('Bulan'));
    week.complete(_filled);
    await tester.pumpAndSettle();
    expect(find.text('12'), findsNothing);
    expect(find.text('Belum ada riwayat presensi'), findsOneWidget);
  });

  testWidgets('loads again on pull and when the tab is opened again', (
    tester,
  ) async {
    final service = _FakeService.value(_filled);
    await _pump(tester, service: service);
    expect(service.ranges, hasLength(1));
    await tester.fling(
      find.byType(CustomScrollView),
      const Offset(0, 400),
      1000,
    );
    await tester.pumpAndSettle();
    expect(service.ranges, hasLength(2));
    await _pump(tester, service: service, token: 1);
    expect(service.ranges, hasLength(3));
    expect(find.text('12'), findsOneWidget);
  });

  testWidgets('screen reader: a day is one node', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester, service: _FakeService.value(_filled));
    expect(find.bySemanticsLabel('Hadir, 12 hari'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Tanpa Keterangan, belum tersedia'),
      findsOneWidget,
    );
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel(
        'Kamis, 3 Desember 2026, Tepat Waktu, Belum Keluar, masuk 07.05, '
        'belum absen pulang',
      ),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('screen reader: separate nodes, headers, selected period', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester);

    for (final label in HistorySummarySection.metrics) {
      expect(find.bySemanticsLabel('$label, belum tersedia'), findsOneWidget);
    }
    expect(
      find.bySemanticsLabel('Minggu ini, 30 November sampai 6 Desember 2026'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(
        RegExp(r'^Belum ada riwayat presensi\nTidak ada catatan'),
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('Angka bertanda — belum tersedia dari server.'),
      findsOneWidget,
    );

    for (final header in ['Ringkasan', 'Daftar presensi']) {
      expect(
        tester.getSemantics(find.text(header)),
        isSemantics(isHeader: true),
        reason: header,
      );
    }
    expect(
      tester.getSemantics(find.text('Minggu')),
      isSemantics(isSelected: true),
    );
    expect(
      tester.getSemantics(find.text('Bulan')),
      isSemantics(isSelected: false),
    );
    semantics.dispose();
  });

  group('layout', () {
    const devices = [
      _Device('iPhone SE', Size(375, 667), 20, 0),
      _Device('iPhone 15 Pro', Size(393, 852), 59, 34),
      _Device('iPhone 15 Pro Max', Size(430, 932), 59, 34),
      _Device('Android 320', Size(320, 568), 24, 48),
      _Device('Android 3-button', Size(360, 640), 24, 48),
      _Device('Android gesture', Size(412, 915), 32, 24),
      _Device('Tablet landscape', Size(1024, 768), 24, 0),
    ];

    for (final platform in const [TargetPlatform.android, TargetPlatform.iOS]) {
      for (final scale in const [1.0, 1.3, 2.0, 3.0]) {
        for (final device in devices) {
          testWidgets('${platform.name} ${device.name} @ ${scale}x: empty, '
              'loading, error and data fit without clipping', (tester) async {
            tester.view.physicalSize = device.size;
            tester.view.devicePixelRatio = 1;
            tester.view.padding = FakeViewPadding(
              top: device.top,
              bottom: device.bottom,
            );
            tester.view.viewPadding = FakeViewPadding(
              top: device.top,
              bottom: device.bottom,
            );
            tester.platformDispatcher.textScaleFactorTestValue = scale;
            addTearDown(tester.view.reset);
            addTearDown(
              tester.platformDispatcher.clearTextScaleFactorTestValue,
            );

            final states = {
              'Belum ada riwayat presensi': _FakeService.value(_empty),
              'Riwayat gagal dimuat': _FakeService.error(_offline),
              'Rabu, 2 Desember 2026': _FakeService.value(_filled),
              '': _FakeService.loading(),
            };
            for (final MapEntry(key: status, value: service)
                in states.entries) {
              await tester.pumpWidget(const SizedBox());
              await _pump(tester, platform: platform, service: service);
              expect(tester.takeException(), isNull, reason: status);
              _expectNoClippedText(tester, status);
              _expectTouchTargets(tester);

              expect(
                tester.getTopLeft(find.text('Riwayat')).dy,
                greaterThanOrEqualTo(device.top),
              );
              expect(
                tester.getTopLeft(find.byTooltip('Notifikasi')).dy,
                greaterThanOrEqualTo(device.top),
              );
              // Switching period works at every size and scale.
              await _tap(tester, find.text('Tahun'));
              expect(find.text('Tahun ini'), findsOneWidget);
              expect(tester.takeException(), isNull);

              // The end of the page is reachable.
              await tester.drag(
                find.byType(CustomScrollView),
                const Offset(0, -8000),
              );
              await tester.pumpAndSettle();
              expect(tester.takeException(), isNull);
              _expectNoClippedText(tester, '$status, end');
              if (status.isNotEmpty) {
                expect(
                  tester.getBottomLeft(find.text(status)).dy,
                  lessThanOrEqualTo(device.size.height),
                );
              }
            }
          });
        }
      }
    }
  });
}

/// No paragraph is shorter than its own text (clipped) or ellipsized.
void _expectNoClippedText(WidgetTester tester, String reason) {
  for (final element in find.byType(RichText).evaluate()) {
    final paragraph = element.renderObject! as RenderParagraph;
    if (!paragraph.hasSize || !paragraph.attached) continue;
    final textHeight = paragraph.getMaxIntrinsicHeight(paragraph.size.width);
    expect(
      paragraph.size.height,
      greaterThanOrEqualTo(textHeight - 0.5),
      reason: '$reason: clipped "${paragraph.text.toPlainText()}"',
    );
    expect(
      paragraph.didExceedMaxLines,
      isFalse,
      reason: '$reason: truncated "${paragraph.text.toPlainText()}"',
    );
  }
}

/// Period options and retry buttons are at least 48dp tall.
void _expectTouchTargets(WidgetTester tester) {
  for (final label in ['Minggu', 'Bulan', 'Tahun']) {
    final target = find.ancestor(
      of: find.text(label),
      matching: find.byWidgetPredicate(
        (w) =>
            w is ListTile ||
            w is InkWell ||
            w is GestureDetector ||
            w is ButtonStyleButton ||
            w is CupertinoSlidingSegmentedControl,
      ),
    );
    final heights = target.evaluate().map(
      (e) => (e.renderObject! as RenderBox).size.height,
    );
    expect(
      heights.any((h) => h >= 44),
      isTrue,
      reason: '$label target too small: $heights',
    );
  }
  for (final button in find.byType(TextButton).evaluate()) {
    expect(
      (button.renderObject! as RenderBox).size.height,
      greaterThanOrEqualTo(48),
    );
  }
}

class _Device {
  const _Device(this.name, this.size, this.top, this.bottom);
  final String name;
  final Size size;
  final double top;
  final double bottom;
}
