import 'package:e_presensimobile/features/dashboard/views/dashboard_manager.dart';
import 'package:e_presensimobile/features/dashboard/views/dashboard_pekerja.dart';
import 'package:e_presensimobile/features/dashboard/views/dashboard_pengawas.dart';
import 'package:e_presensimobile/shared/models/user_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void _useDashboardTestViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(400, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void _expectQuickAccessBeforeAttendanceChart(WidgetTester tester) {
  final quickAccessTop = tester.getTopLeft(find.text('Akses Cepat')).dy;
  final attendanceChartTop = tester
      .getTopLeft(find.text('Kehadiran Karyawan'))
      .dy;
  expect(quickAccessTop, lessThan(attendanceChartTop));
}

void main() {
  testWidgets('pekerja dashboard shows empty states instead of sample data', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: DashboardPekerja(
          user: UserModel(
            id: 1,
            email: 'pekerja@example.com',
            name: 'Pekerja',
            role: 'pekerja',
          ),
        ),
      ),
    );

    expect(find.text('DATA CONTOH'), findsNothing);
    expect(find.text('Absensi Masuk Berhasil'), findsNothing);
    expect(find.text('Ringkasan Kehadiran'), findsOneWidget);
    expect(find.text('Rasio kehadiran'), findsOneWidget);
    expect(find.text('Sisa cuti tahunan'), findsOneWidget);
    expect(find.text('Total lembur'), findsOneWidget);
    expect(find.text('Absensi terakhir'), findsOneWidget);
    await tester.drag(
      find.byType(CustomScrollView).first,
      const Offset(0, -900),
    );
    await tester.pumpAndSettle();
    expect(find.text('Belum ada aktivitas'), findsOneWidget);
  });

  testWidgets('pengawas dashboard does not show hardcoded approval counts', (
    tester,
  ) async {
    _useDashboardTestViewport(tester);
    await tester.pumpWidget(
      const MaterialApp(
        home: DashboardPengawas(
          user: UserModel(
            id: 2,
            email: 'pengawas@example.com',
            name: 'Pengawas',
            role: 'pengawas',
          ),
        ),
      ),
    );

    expect(find.text('DATA CONTOH'), findsNothing);
    expect(find.text('Siti Aminah'), findsNothing);
    expect(find.text('Ringkasan Karyawan'), findsOneWidget);
    expect(find.text('Menunggu validasi'), findsOneWidget);
    expect(find.text('Lembur'), findsNWidgets(2));
    expect(find.text('Kunjungan dinas'), findsOneWidget);
    expect(find.text('Karyawan cuti & izin'), findsOneWidget);
    expect(find.text('Kehadiran Karyawan'), findsOneWidget);
    _expectQuickAccessBeforeAttendanceChart(tester);
    await tester.drag(
      find.byType(CustomScrollView).first,
      const Offset(0, -900),
    );
    await tester.pumpAndSettle();
    expect(find.text('Belum ada pengajuan'), findsOneWidget);
  });

  testWidgets('manager dashboard does not show hardcoded approval records', (
    tester,
  ) async {
    _useDashboardTestViewport(tester);
    await tester.pumpWidget(
      const MaterialApp(
        home: DashboardManager(
          user: UserModel(
            id: 3,
            email: 'manager@example.com',
            name: 'Manager',
            role: 'manager',
          ),
        ),
      ),
    );

    expect(find.text('DATA CONTOH'), findsNothing);
    expect(find.text('Adi Saputra'), findsNothing);
    expect(find.text('Ringkasan Karyawan'), findsOneWidget);
    expect(find.text('Menunggu validasi'), findsOneWidget);
    expect(find.text('Lembur'), findsOneWidget);
    expect(find.text('Kunjungan dinas'), findsOneWidget);
    expect(find.text('Karyawan cuti & izin'), findsOneWidget);
    expect(find.text('Kehadiran Karyawan'), findsOneWidget);
    _expectQuickAccessBeforeAttendanceChart(tester);
    await tester.drag(
      find.byType(CustomScrollView).first,
      const Offset(0, -900),
    );
    await tester.pumpAndSettle();
    expect(find.text('Tidak ada pengajuan menunggu'), findsOneWidget);
  });
}
