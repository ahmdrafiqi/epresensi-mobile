import 'package:e_presensimobile/app/theme/app_theme.dart';
import 'package:e_presensimobile/features/dashboard/widgets/quick_access_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

Future<({List<String> taps})> _pump(
  WidgetTester tester, {
  required double width,
  double textScale = 1,
}) async {
  tester.view.physicalSize = Size(width, 800);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  final taps = <String>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: ListView(
          children: [
            QuickAccessSection(
              onNavigateToAttendance: () => taps.add('attendance'),
              onNavigateToRequests: () => taps.add('requests'),
              onNavigateToHistory: () => taps.add('history'),
            ),
          ],
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return (taps: taps);
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('offers only implemented destinations: Absensi, Cuti, Izin, '
      'Riwayat', (tester) async {
    final result = await _pump(tester, width: 360);

    expect(find.text('Akses Cepat'), findsOneWidget);
    expect(find.text('Absensi'), findsOneWidget);
    expect(find.text('Cuti'), findsOneWidget);
    expect(find.text('Izin'), findsOneWidget);
    expect(find.text('Riwayat'), findsOneWidget);
    expect(find.text('Lembur'), findsNothing);
    expect(find.byType(QuickActionTile), findsNWidgets(4));

    for (final label in ['Absensi', 'Cuti', 'Izin', 'Riwayat']) {
      await tester.tap(find.text(label));
    }
    expect(result.taps, ['attendance', 'requests', 'requests', 'history']);
  });

  testWidgets('shows one row of four at normal text size', (tester) async {
    await _pump(tester, width: 360);

    final tops = tester
        .widgetList<QuickActionTile>(find.byType(QuickActionTile))
        .map((tile) => tester.getTopLeft(find.byWidget(tile)).dy)
        .toSet();
    expect(tops, hasLength(1));
  });

  testWidgets('reflows to a 2x2 grid at large text without overflow', (
    tester,
  ) async {
    await _pump(tester, width: 320, textScale: 2);

    final tops = tester
        .widgetList<QuickActionTile>(find.byType(QuickActionTile))
        .map((tile) => tester.getTopLeft(find.byWidget(tile)).dy)
        .toSet();
    expect(tops, hasLength(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('every action meets the 48dp touch target', (tester) async {
    await _pump(tester, width: 320);

    for (final tile in tester.widgetList(find.byType(QuickActionTile))) {
      final size = tester.getSize(find.byWidget(tile));
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    }
  });
}
