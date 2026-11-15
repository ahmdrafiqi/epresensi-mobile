import 'package:e_presensimobile/features/attendance/views/attendance_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('menampilkan pratinjau presensi dengan data contoh', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: AttendancePage())),
    );

    expect(find.text('Lokasi kantor'), findsOneWidget);
    expect(find.text('DEMO UI'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('PETA ILUSTRASI'), 250);
    expect(find.text('PETA ILUSTRASI'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Verifikasi Wajah'), 250);
    expect(find.text('Verifikasi Wajah'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Absen Masuk'), 250);
    expect(find.text('Absen Masuk'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Absen Pulang'), 250);
    expect(find.text('Absen Pulang'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('hanya simulasi lokal'),
      250,
    );
    expect(find.textContaining('hanya simulasi lokal'), findsOneWidget);
  });

  testWidgets('aksi absensi hanya mengubah state simulasi lokal', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: AttendancePage())),
    );

    await tester.scrollUntilVisible(find.text('Absen Masuk'), 250);
    await tester.tap(find.text('Absen Masuk'));
    await tester.pump();
    expect(
      find.text('Selesaikan verifikasi wajah simulasi terlebih dahulu.'),
      findsOneWidget,
    );

    await tester.pump(const Duration(seconds: 5));
    await tester.scrollUntilVisible(
      find.byTooltip('Simulasikan verifikasi wajah'),
      250,
    );
    await tester.tap(find.byTooltip('Simulasikan verifikasi wajah'));
    await tester.pump();
    expect(find.text('Siap (simulasi)'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.scrollUntilVisible(find.text('Absen Masuk'), 250);
    await tester.tap(find.text('Absen Masuk'));
    await tester.pump();
    expect(find.textContaining('Masuk · '), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.scrollUntilVisible(find.text('Absen Pulang'), 250);
    await tester.tap(find.text('Absen Pulang'));
    await tester.pump();
    expect(find.textContaining('Pulang · '), findsOneWidget);
  });

  testWidgets('layout tetap dapat digunakan pada layar sempit', (tester) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: AttendancePage())),
    );

    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(find.text('Verifikasi Wajah'), 250);
    expect(find.text('Verifikasi Wajah'), findsOneWidget);
  });
}
