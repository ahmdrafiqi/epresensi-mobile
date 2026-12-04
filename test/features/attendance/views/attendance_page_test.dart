import 'package:e_presensimobile/app/theme/app_colors.dart';
import 'package:e_presensimobile/features/attendance/data/attendance_capture_service.dart';
import 'package:e_presensimobile/features/attendance/models/attendance_capture.dart';
import 'package:e_presensimobile/features/attendance/views/attendance_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('menampilkan status lokasi GPS tanpa data contoh', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: AttendancePage())),
    );

    final header = tester.widget<SliverAppBar>(find.byType(SliverAppBar));
    expect(header.backgroundColor, AppColors.primaryRed);
    expect(
      tester.widget<Text>(find.text('Presensi')).style?.color,
      AppColors.whitePrimary,
    );
    expect(find.text('Lokasi GPS'), findsOneWidget);
    expect(find.text('CONTOH'), findsNothing);
    expect(find.text('PETA ILUSTRASI'), findsNothing);
    expect(find.byTooltip('Notifikasi'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Foto bukti presensi'), 250);
    expect(find.text('Foto bukti presensi'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Absen Masuk · Ambil foto'), 250);
    expect(find.text('Absen Masuk · Ambil foto'), findsOneWidget);
  });

  testWidgets('presensi meminta lokasi lalu foto dan memakai metadata foto', (
    tester,
  ) async {
    final captureService = FakeAttendanceCaptureService();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: AttendancePage(captureService: captureService)),
      ),
    );

    final checkInButton = find.text('Absen Masuk · Ambil foto');
    await tester.ensureVisible(checkInButton);
    await tester.pumpAndSettle();
    await tester.tap(checkInButton);
    await tester.pumpAndSettle();

    expect(captureService.locationRequests, 1);
    expect(captureService.photoRequests, 1);
    expect(find.text('-6.200000'), findsOneWidget);
    expect(find.text('106.816666'), findsOneWidget);
    expect(find.text('Waktu foto · perangkat'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Konfirmasi Absen Masuk'), 250);
    expect(find.text('Konfirmasi Absen Masuk'), findsOneWidget);

    final confirmButton = find.text('Konfirmasi Absen Masuk');
    await tester.ensureVisible(confirmButton);
    await tester.pumpAndSettle();
    await tester.tap(confirmButton);
    await tester.pump();
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 800));
    await tester.pumpAndSettle();

    expect(find.text('BELUM TERKIRIM'), findsOneWidget);
    expect(find.textContaining('Data belum dikirim ke server'), findsOneWidget);

    final checkOutButton = find.text('Absen Pulang · Ambil foto');
    await tester.scrollUntilVisible(checkOutButton, 250);
    await tester.ensureVisible(checkOutButton);
    await tester.pumpAndSettle();
    await tester.tap(checkOutButton);
    await tester.pumpAndSettle();
    expect(captureService.locationRequests, 2);
    expect(captureService.photoRequests, 2);

    final confirmCheckOutButton = find.text('Konfirmasi Absen Pulang');
    await tester.scrollUntilVisible(confirmCheckOutButton, 250);
    await tester.ensureVisible(confirmCheckOutButton);
    await tester.pumpAndSettle();
    await tester.tap(confirmCheckOutButton);
    await tester.pump();
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 800));
    await tester.pumpAndSettle();
    expect(find.text('PRATINJAU LOKAL'), findsOneWidget);
  });

  testWidgets('lokasi yang ditolak menghentikan proses sebelum kamera', (
    tester,
  ) async {
    final captureService = FakeAttendanceCaptureService(
      locationFailureMessage: 'Izin lokasi test ditolak.',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: AttendancePage(captureService: captureService)),
      ),
    );

    final checkInButton = find.text('Absen Masuk · Ambil foto');
    await tester.ensureVisible(checkInButton);
    await tester.pumpAndSettle();
    await tester.tap(checkInButton);
    await tester.pump();

    expect(captureService.locationRequests, 1);
    expect(captureService.photoRequests, 0);
    expect(find.text('Konfirmasi Absen Masuk'), findsNothing);
    expect(find.text('Izin lokasi test ditolak.'), findsWidgets);
  });

  testWidgets('pembatalan kamera tidak membuat pratinjau presensi', (
    tester,
  ) async {
    final captureService = FakeAttendanceCaptureService(cancelPhoto: true);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: AttendancePage(captureService: captureService)),
      ),
    );

    final checkInButton = find.text('Absen Masuk · Ambil foto');
    await tester.scrollUntilVisible(checkInButton, 250);
    await tester.ensureVisible(checkInButton);
    await tester.pumpAndSettle();
    await tester.tap(checkInButton);
    await tester.pumpAndSettle();

    expect(captureService.locationRequests, 1);
    expect(captureService.photoRequests, 1);
    expect(find.text('Konfirmasi Absen Masuk'), findsNothing);
    expect(
      find.text('Pengambilan foto dibatalkan. Presensi belum dicatat.'),
      findsOneWidget,
    );
  });

  testWidgets('layout tetap dapat digunakan pada layar sempit', (tester) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AttendancePage(captureService: FakeAttendanceCaptureService()),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(find.text('Foto bukti presensi'), 250);
    expect(find.text('Foto bukti presensi'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class FakeAttendanceCaptureService implements AttendanceCaptureService {
  final String? locationFailureMessage;
  final bool cancelPhoto;

  int locationRequests = 0;
  int photoRequests = 0;

  FakeAttendanceCaptureService({
    this.locationFailureMessage,
    this.cancelPhoto = false,
  });

  @override
  Future<AttendanceLocation> getCurrentLocation() async {
    locationRequests++;
    final failureMessage = locationFailureMessage;
    if (failureMessage != null) {
      throw AttendanceCaptureException(failureMessage);
    }
    return AttendanceLocation(
      latitude: -6.2,
      longitude: 106.816666,
      accuracyMeters: 8,
      recordedAt: DateTime(2026, 12, 5, 9, 30),
    );
  }

  @override
  Future<String?> takePhoto() async {
    photoRequests++;
    return cancelPhoto ? null : 'assets/images/profile.jpg';
  }
}
