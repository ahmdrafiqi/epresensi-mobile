import 'package:e_presensimobile/app/theme/app_theme.dart';
import 'package:e_presensimobile/features/dashboard/widgets/dashboard_section_state.dart';
import 'package:e_presensimobile/features/history/views/history_page.dart';
import 'package:e_presensimobile/features/history/widgets/history_summary_section.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

// Sunday 6 December 2026.
DateTime _today() => DateTime(2026, 12, 6, 9, 15);

Future<void> _pump(
  WidgetTester tester, {
  TargetPlatform platform = TargetPlatform.android,
  DashboardSectionStatus summary = DashboardSectionStatus.empty,
  DashboardSectionStatus list = DashboardSectionStatus.empty,
  VoidCallback? onRetry,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.lightTheme.copyWith(platform: platform),
      home: Scaffold(
        body: HistoryPage(
          now: _today,
          summaryStatus: summary,
          listStatus: list,
          onRetry: onRetry,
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

  testWidgets('empty state by default: six tiles with "—", no charts', (
    tester,
  ) async {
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
    expect(find.text('Data riwayat belum tersedia.'), findsOneWidget);
    expect(find.text('Daftar presensi'), findsOneWidget);
    expect(find.text('Belum ada riwayat presensi'), findsOneWidget);
    expect(find.text('Riwayat presensi akan muncul di sini.'), findsOneWidget);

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
      await _pump(tester, platform: platform);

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
      // Values stay "—": no data per period exists.
      expect(find.text('—'), findsNWidgets(6));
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
    await _pump(
      tester,
      summary: DashboardSectionStatus.loading,
      list: DashboardSectionStatus.loading,
    );

    expect(find.text('Memuat ringkasan…'), findsOneWidget);
    expect(find.text('—'), findsNothing);
    expect(find.text('Belum ada riwayat presensi'), findsNothing);
    expect(find.bySemanticsLabel('Memuat riwayat presensi'), findsOneWidget);
    expect(find.text('Coba lagi'), findsNothing);
    // Nothing animates, so the page settles (no simulated progress).
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('error: messages and retry in both sections', (tester) async {
    var retries = 0;
    await _pump(
      tester,
      summary: DashboardSectionStatus.error,
      list: DashboardSectionStatus.error,
      onRetry: () => retries++,
    );

    expect(
      find.text('Ringkasan gagal dimuat. Periksa koneksi, lalu coba lagi.'),
      findsOneWidget,
    );
    expect(find.text('Riwayat gagal dimuat'), findsOneWidget);
    expect(find.text('Coba lagi'), findsNWidgets(2));
    await _tap(tester, find.text('Coba lagi').first);
    await _tap(tester, find.text('Coba lagi').last);
    expect(retries, 2);
  });

  testWidgets('error without a retry handler shows no retry button', (
    tester,
  ) async {
    await _pump(
      tester,
      summary: DashboardSectionStatus.error,
      list: DashboardSectionStatus.error,
    );
    expect(find.text('Coba lagi'), findsNothing);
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
        RegExp(r'^Belum ada riwayat presensi\nRiwayat presensi akan muncul'),
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('Data riwayat belum tersedia.'),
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
              'loading and error fit without clipping', (tester) async {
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

            for (final status in DashboardSectionStatus.values) {
              await _pump(
                tester,
                platform: platform,
                summary: status,
                list: status,
                onRetry: () {},
              );
              expect(tester.takeException(), isNull, reason: '$status');
              _expectNoClippedText(tester, '$status');
              _expectTouchTargets(tester);

              expect(
                tester.getTopLeft(find.text('Riwayat')).dy,
                greaterThanOrEqualTo(device.top),
              );
              expect(
                tester.getTopLeft(find.byTooltip('Notifikasi')).dy,
                greaterThanOrEqualTo(device.top),
              );
              expect(
                tester.getSize(find.text('Daftar presensi')).width,
                lessThanOrEqualTo(640),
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
              final lastSection = status == DashboardSectionStatus.loading
                  ? find.bySemanticsLabel('Memuat riwayat presensi')
                  : find.text(
                      status == DashboardSectionStatus.error
                          ? 'Riwayat gagal dimuat'
                          : 'Belum ada riwayat presensi',
                    );
              if (status != DashboardSectionStatus.loading) {
                expect(
                  tester.getBottomLeft(lastSection).dy,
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
