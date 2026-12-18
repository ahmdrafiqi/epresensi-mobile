import 'package:e_presensimobile/features/dashboard/widgets/dashboard_navigation_bar.dart';
import 'package:e_presensimobile/features/attendance/views/attendance_page.dart';
import 'package:e_presensimobile/features/dashboard/views/dashboard_pekerja.dart';
import 'package:e_presensimobile/features/dashboard/views/dashboard_manager.dart';
import 'package:e_presensimobile/features/dashboard/views/dashboard_pengawas.dart';
import 'package:e_presensimobile/shared/models/user_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _expectTabPage(
  WidgetTester tester, {
  required Widget dashboard,
  required String destination,
  required String visibleText,
  String homeText = 'Selamat Datang,',
}) async {
  await tester.pumpWidget(MaterialApp(home: dashboard));

  await tester.tap(
    find.descendant(
      of: find.byType(DashboardNavigationBar),
      matching: find.text(destination),
    ),
  );
  await tester.pumpAndSettle();

  if (destination == 'Presensi') {
    expect(find.byType(AttendancePage), findsOneWidget);
  } else {
    expect(find.text(visibleText), findsOneWidget);
  }
  if (destination == 'Pengajuan') {
    expect(
      tester
          .widget<DashboardNavigationBar>(find.byType(DashboardNavigationBar))
          .selectedIndex,
      2,
    );
  }

  await tester.tap(
    find.descendant(
      of: find.byType(DashboardNavigationBar),
      matching: find.text('Beranda'),
    ),
  );
  await tester.pumpAndSettle();
  expect(find.text(homeText), findsOneWidget);
}

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));
  testWidgets('navbar pekerja membuka halaman setiap tab', (tester) async {
    const dashboard = DashboardPekerja(
      user: UserModel(
        id: 1,
        email: 'pekerja@example.com',
        name: 'Pekerja',
        role: 'pekerja',
      ),
    );

    await _expectTabPage(
      tester,
      dashboard: dashboard,
      destination: 'Presensi',
      visibleText: 'Verifikasi Wajah',
      homeText: 'Presensi hari ini',
    );
    await _expectTabPage(
      tester,
      dashboard: dashboard,
      destination: 'Pengajuan',
      visibleText: 'Kirim pengajuan',
      homeText: 'Presensi hari ini',
    );
    await _expectTabPage(
      tester,
      dashboard: dashboard,
      destination: 'Riwayat',
      visibleText: 'Daftar presensi',
      homeText: 'Presensi hari ini',
    );

    await tester.pumpWidget(MaterialApp(home: dashboard));
    await tester.tap(
      find.descendant(
        of: find.byType(DashboardNavigationBar),
        matching: find.text('Profil'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Informasi akun'), findsOneWidget);
  });

  testWidgets('navbar manager membuka halaman setiap tab', (tester) async {
    const dashboard = DashboardManager(
      user: UserModel(
        id: 2,
        email: 'manager@example.com',
        name: 'Manager',
        role: 'manager',
      ),
    );

    await _expectTabPage(
      tester,
      dashboard: dashboard,
      destination: 'Presensi',
      visibleText: 'Verifikasi Wajah',
      homeText: 'Persetujuan tim',
    );
    await _expectTabPage(
      tester,
      dashboard: dashboard,
      destination: 'Pengajuan',
      visibleText: 'Kirim pengajuan',
      homeText: 'Persetujuan tim',
    );
    await _expectTabPage(
      tester,
      dashboard: dashboard,
      destination: 'Riwayat',
      visibleText: 'Daftar presensi',
      homeText: 'Persetujuan tim',
    );

    await tester.pumpWidget(MaterialApp(home: dashboard));
    await tester.tap(
      find.descendant(
        of: find.byType(DashboardNavigationBar),
        matching: find.text('Profil'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Informasi akun'), findsOneWidget);
  });

  testWidgets('navbar pengawas membuka halaman setiap tab', (tester) async {
    const dashboard = DashboardPengawas(
      user: UserModel(
        id: 3,
        email: 'pengawas@example.com',
        name: 'Pengawas',
        role: 'pengawas',
      ),
    );

    await _expectTabPage(
      tester,
      dashboard: dashboard,
      destination: 'Presensi',
      visibleText: 'Verifikasi Wajah',
      homeText: 'Validasi tim',
    );
    await _expectTabPage(
      tester,
      dashboard: dashboard,
      destination: 'Validasi',
      visibleText: 'Selesai',
      homeText: 'Validasi tim',
    );
    await _expectTabPage(
      tester,
      dashboard: dashboard,
      destination: 'Riwayat',
      visibleText: 'Daftar presensi',
      homeText: 'Validasi tim',
    );

    await tester.pumpWidget(MaterialApp(home: dashboard));
    await tester.tap(
      find.descendant(
        of: find.byType(DashboardNavigationBar),
        matching: find.text('Profil'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Informasi akun'), findsOneWidget);
  });
}
