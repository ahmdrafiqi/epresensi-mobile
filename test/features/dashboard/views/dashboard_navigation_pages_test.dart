import 'package:e_presensimobile/features/attendance/views/attendance_page.dart';
import 'package:e_presensimobile/features/dashboard/views/dashboard_pekerja.dart';
import 'package:e_presensimobile/features/dashboard/views/dashboard_manager.dart';
import 'package:e_presensimobile/features/dashboard/views/dashboard_pengawas.dart';
import 'package:e_presensimobile/shared/models/user_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _expectTabPage(
  WidgetTester tester, {
  required Widget dashboard,
  required String destination,
  required String visibleText,
}) async {
  await tester.pumpWidget(MaterialApp(home: dashboard));

  await tester.tap(
    find.descendant(
      of: find.byType(NavigationBar),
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
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      2,
    );
  }

  await tester.tap(
    find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text('Beranda'),
    ),
  );
  await tester.pumpAndSettle();
  expect(find.text('Selamat Datang,'), findsOneWidget);
}

void main() {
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
    );
    await _expectTabPage(
      tester,
      dashboard: dashboard,
      destination: 'Pengajuan',
      visibleText: 'Pengajuan Cuti & Izin',
    );
    await _expectTabPage(
      tester,
      dashboard: dashboard,
      destination: 'Riwayat',
      visibleText: 'Ringkasan absensi',
    );

    await tester.pumpWidget(MaterialApp(home: dashboard));
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Profil'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Ubah Password'), findsOneWidget);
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
    );
    await _expectTabPage(
      tester,
      dashboard: dashboard,
      destination: 'Pengajuan',
      visibleText: 'Pengajuan Cuti & Izin',
    );
    await _expectTabPage(
      tester,
      dashboard: dashboard,
      destination: 'Riwayat',
      visibleText: 'Ringkasan absensi',
    );

    await tester.pumpWidget(MaterialApp(home: dashboard));
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Profil'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Ubah Password'), findsOneWidget);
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
    );
    await _expectTabPage(
      tester,
      dashboard: dashboard,
      destination: 'Approval',
      visibleText: 'Ini halaman Approval',
    );
    await _expectTabPage(
      tester,
      dashboard: dashboard,
      destination: 'Riwayat',
      visibleText: 'Ringkasan absensi',
    );

    await tester.pumpWidget(MaterialApp(home: dashboard));
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Profil'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Ubah Password'), findsOneWidget);
  });
}
