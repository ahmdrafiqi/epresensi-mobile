import 'package:e_presensimobile/features/history/views/history_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows attendance overview and punctuality without fake values', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: HistoryPage())),
    );

    expect(find.text('Ringkasan absensi'), findsOneWidget);
    expect(find.text('Minggu'), findsOneWidget);
    expect(find.text('Bulan'), findsOneWidget);
    expect(find.text('Tahun'), findsOneWidget);
    expect(find.text('Hadir'), findsOneWidget);
    expect(find.text('Izin'), findsOneWidget);
    expect(find.text('Cuti'), findsOneWidget);
    expect(find.text('Tanpa keterangan'), findsOneWidget);
    expect(find.text('Ketepatan waktu'), findsOneWidget);
    expect(find.text('Tepat waktu'), findsOneWidget);
    expect(find.text('Telat'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Riwayat 7 hari terakhir'), 250);
    expect(find.text('Riwayat 7 hari terakhir'), findsOneWidget);
    expect(find.text('—%'), findsNWidgets(7));
    expect(tester.takeException(), isNull);
  });

  testWidgets('periode ringkasan dapat diganti', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: HistoryPage())),
    );

    await tester.tap(find.text('Bulan'));
    await tester.pumpAndSettle();
    expect(find.text('Bulan ini'), findsNWidgets(2));

    await tester.tap(find.text('Tahun'));
    await tester.pumpAndSettle();
    expect(find.text('Tahun ini'), findsNWidgets(2));
  });

  testWidgets('layout riwayat tetap muat di layar sempit', (tester) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: HistoryPage())),
    );

    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(
      find.text('Belum ada riwayat kehadiran'),
      250,
    );
    expect(find.text('Belum ada riwayat kehadiran'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
