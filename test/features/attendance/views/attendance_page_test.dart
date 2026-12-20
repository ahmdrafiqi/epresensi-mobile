import 'dart:async';

import 'package:e_presensimobile/app/theme/app_theme.dart';
import 'package:e_presensimobile/features/attendance/data/attendance_capture_service.dart';
import 'package:e_presensimobile/features/attendance/data/attendance_service.dart';
import 'package:e_presensimobile/features/attendance/models/attendance_capture.dart';
import 'package:e_presensimobile/features/attendance/models/attendance_today.dart';
import 'package:e_presensimobile/features/attendance/models/work_area.dart';
import 'package:e_presensimobile/features/attendance/views/attendance_page.dart';
import 'package:e_presensimobile/shared/data/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

const _sentDataNotice =
    'Foto dan lokasi Anda dikirim ke server saat presensi dikonfirmasi. '
    'Jam presensi memakai jam server.';

Future<void> _pumpPage(
  WidgetTester tester,
  FakeAttendanceCaptureService service, {
  TargetPlatform? platform,
  FakeAttendanceService? server,
  DateTime Function()? now,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      routes: {'/login': (_) => const Text('Halaman login')},
      theme: platform == null
          ? AppTheme.lightTheme
          : AppTheme.lightTheme.copyWith(platform: platform),
      home: Scaffold(
        body: AttendancePage(
          captureService: service,
          attendanceService: server ?? FakeAttendanceService(),
          now: now ?? () => DateTime(2026, 12, 6, 8, 42),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tapText(WidgetTester tester, String text) async {
  final finder = find.text(text);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

FilledButton _primaryButton(WidgetTester tester) =>
    tester.widget<FilledButton>(find.byType(FilledButton));

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('initial state: status, steps and sent-data notice, no '
      'sample data', (tester) async {
    await _pumpPage(tester, FakeAttendanceCaptureService());

    final header = tester.widget<SliverAppBar>(find.byType(SliverAppBar));
    expect(header.backgroundColor, Colors.transparent);
    expect(find.byTooltip('Notifikasi'), findsOneWidget);

    expect(find.text('Presensi hari ini'), findsOneWidget);
    expect(find.text('Minggu, 6 Desember 2026'), findsOneWidget);
    expect(find.text('08:42'), findsOneWidget);
    expect(find.text('Belum absen masuk'), findsOneWidget);
    expect(find.text('--:--'), findsNWidgets(2));
    expect(find.text(_sentDataNotice), findsOneWidget);

    // One primary action; check-out is not offered before check-in.
    expect(find.byType(FilledButton), findsOneWidget);
    expect(find.text('Absen Masuk'), findsOneWidget);
    expect(find.text('Absen Pulang'), findsNothing);

    expect(find.text('Langkah absen masuk'), findsOneWidget);
    expect(find.text('Lokasi GPS'), findsOneWidget);
    expect(find.text('Foto wajah'), findsOneWidget);
    expect(find.text('Konfirmasi'), findsOneWidget);
    expect(find.text('Belum diambil'), findsNWidgets(2));
    expect(find.text('Bukti presensi'), findsNothing);
    expect(find.textContaining('CONTOH'), findsNothing);
  });

  testWidgets('check-in and check-out: location, then photo, then confirm', (
    tester,
  ) async {
    final service = FakeAttendanceCaptureService();
    await _pumpPage(tester, service);

    await _tapText(tester, 'Absen Masuk');
    expect(service.locationRequests, 1);
    expect(service.photoRequests, 1);

    // Coordinates are shown, small and secondary, in the location step.
    expect(find.text('Lat -6.200000 · Long 106.816666'), findsOneWidget);
    expect(find.text('Akurasi ±8 m · diambil 09:30'), findsOneWidget);
    expect(find.text('Bukti presensi'), findsOneWidget);
    expect(find.text('Siap dikonfirmasi'), findsOneWidget);
    expect(find.text('Ambil ulang foto dan lokasi'), findsOneWidget);
    expect(find.text('Konfirmasi Absen Masuk'), findsOneWidget);

    await _tapText(tester, 'Konfirmasi Absen Masuk');
    expect(find.text('Sudah absen masuk'), findsOneWidget);
    expect(find.text('07:31'), findsOneWidget);
    expect(
      find.text('Absen Masuk berhasil dicatat di server.'),
      findsOneWidget,
    );
    expect(find.text('--:--'), findsOneWidget); // Pulang only
    expect(find.text('Bukti presensi'), findsNothing);
    expect(find.text('Absen Pulang'), findsOneWidget);

    await _tapText(tester, 'Absen Pulang');
    expect(service.locationRequests, 2);
    expect(service.photoRequests, 2);
    expect(find.text('Langkah absen pulang'), findsOneWidget);

    await _tapText(tester, 'Konfirmasi Absen Pulang');
    expect(find.text('Sudah absen pulang'), findsOneWidget);
    expect(find.text('--:--'), findsNothing);
    expect(find.text('Presensi hari ini selesai'), findsOneWidget);
    expect(_primaryButton(tester).onPressed, isNull);
    expect(find.text(_sentDataNotice), findsOneWidget);
  });

  testWidgets('screen reader: each step reads with its own details, the '
      'sent-data notice is a separate node', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pumpPage(tester, FakeAttendanceCaptureService());
    await _tapText(tester, 'Absen Masuk');

    expect(
      find.bySemanticsLabel(
        RegExp(r'^Langkah 1, Lokasi GPS, Selesai\nAkurasi ±8 m'),
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(
        RegExp(r'^Langkah 2, Foto wajah, Selesai\nDiambil \d\d:\d\d$'),
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(RegExp(r'^Langkah 3, Konfirmasi, Siap')),
      findsOneWidget,
    );
    // Exact match: not merged into the card header or any other text.
    expect(find.bySemanticsLabel(_sentDataNotice), findsOneWidget);
    expect(find.bySemanticsLabel('Status: Belum absen masuk'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('retake replaces the pending evidence', (tester) async {
    final service = FakeAttendanceCaptureService();
    await _pumpPage(tester, service);

    await _tapText(tester, 'Absen Masuk');
    await _tapText(tester, 'Ambil ulang foto dan lokasi');
    expect(service.locationRequests, 2);
    expect(service.photoRequests, 2);
    expect(find.text('Konfirmasi Absen Masuk'), findsOneWidget);
  });

  testWidgets('denied location stops before the camera; error shown once', (
    tester,
  ) async {
    final service = FakeAttendanceCaptureService(
      locationFailure: const AttendanceCaptureException(
        'Izin lokasi test ditolak.',
        kind: AttendanceCaptureErrorKind.locationPermissionDenied,
      ),
    );
    await _pumpPage(tester, service);

    await _tapText(tester, 'Absen Masuk');
    expect(service.locationRequests, 1);
    expect(service.photoRequests, 0);
    expect(find.text('Konfirmasi Absen Masuk'), findsNothing);
    expect(find.text('Izin lokasi test ditolak.'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    expect(find.text('Gagal'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
    // Retry-able: no settings shortcut.
    expect(find.textContaining('Buka Pengaturan'), findsNothing);

    service.locationFailure = null;
    await _tapText(tester, 'Coba lagi');
    expect(service.photoRequests, 1);
    expect(find.text('Konfirmasi Absen Masuk'), findsOneWidget);
  });

  const mocked = AttendanceCaptureException(
    'Lokasi palsu terdeteksi (test).',
    kind: AttendanceCaptureErrorKind.mockedLocation,
  );

  testWidgets('fake location blocks the camera until it is gone', (
    tester,
  ) async {
    final service = FakeAttendanceCaptureService(locationFailure: mocked);
    await _pumpPage(tester, service);

    await _tapText(tester, 'Absen Masuk');
    expect(service.photoRequests, 0);
    expect(find.text('Lokasi palsu'), findsOneWidget);
    expect(find.text(mocked.message), findsOneWidget);
    expect(find.text('Konfirmasi Absen Masuk'), findsNothing);

    service.locationFailure = null;
    await _tapText(tester, 'Coba lagi');
    expect(find.text('Lokasi palsu'), findsNothing);
    expect(find.text('Konfirmasi Absen Masuk'), findsOneWidget);
  });

  testWidgets('fake location on refresh discards the pending capture', (
    tester,
  ) async {
    final service = FakeAttendanceCaptureService();
    await _pumpPage(tester, service);
    await _tapText(tester, 'Absen Masuk');
    expect(find.text('Konfirmasi Absen Masuk'), findsOneWidget);

    service.locationFailure = mocked;
    await _tapText(tester, 'Perbarui lokasi');
    expect(find.text('Konfirmasi Absen Masuk'), findsNothing);
    expect(find.text('Bukti presensi'), findsNothing);
    expect(find.text('Coba lagi'), findsOneWidget);
  });

  group('work area', () {
    // The fake device is at -6.2, 106.816666.
    WorkArea area({double latitude = -6.2, bool exempt = false}) => WorkArea(
      isExempt: exempt,
      locations: [
        WorkLocation(
          latitude: latitude,
          longitude: 106.816666,
          radiusMeters: 200,
        ),
      ],
    );

    testWidgets('outside: refused before the camera, then inside works', (
      tester,
    ) async {
      final service = FakeAttendanceCaptureService();
      final server = FakeAttendanceService()
        ..today = AttendanceToday(workArea: area(latitude: -6.21));
      await _pumpPage(tester, service, server: server);

      await _tapText(tester, 'Absen Masuk');
      expect(service.photoRequests, 0);
      expect(find.text('Di luar lokasi kerja'), findsOneWidget);
      expect(
        find.text(
          'Anda berada sekitar 1,1 km dari lokasi kerja. Absen hanya bisa '
          'dalam jarak 200 m.',
        ),
        findsOneWidget,
      );
      expect(find.text('Konfirmasi Absen Masuk'), findsNothing);

      service.latitude = -6.2091;
      await _tapText(tester, 'Coba lagi');
      expect(service.photoRequests, 1);
      expect(find.text('Jarak ke lokasi kerja 101 m'), findsOneWidget);
      expect(find.text('Konfirmasi Absen Masuk'), findsOneWidget);

      // Walking away before confirming.
      service.latitude = -6.2;
      await _tapText(tester, 'Perbarui lokasi');
      expect(find.text('Konfirmasi Absen Masuk'), findsNothing);
    });

    testWidgets('outside on an official trip: accepted and marked', (
      tester,
    ) async {
      final service = FakeAttendanceCaptureService();
      final server = FakeAttendanceService()
        ..today = AttendanceToday(
          workArea: area(latitude: -6.21, exempt: true),
        );
      await _pumpPage(tester, service, server: server);

      await _tapText(tester, 'Absen Masuk');
      expect(
        find.text(
          'Di luar lokasi kerja (1,1 km). Diterima karena Anda sedang dinas.',
        ),
        findsOneWidget,
      );
      await _tapText(tester, 'Konfirmasi Absen Masuk');
      expect(server.sent, ['in']);
    });
  });

  testWidgets('GPS off offers the location settings', (tester) async {
    final service = FakeAttendanceCaptureService(
      locationFailure: const AttendanceCaptureException(
        'GPS mati.',
        kind: AttendanceCaptureErrorKind.locationServiceDisabled,
      ),
    );
    await _pumpPage(tester, service);

    await _tapText(tester, 'Absen Masuk');
    expect(find.text('GPS mati.'), findsOneWidget);
    await _tapText(tester, 'Buka Pengaturan Lokasi');
    expect(service.locationSettingsOpened, 1);
    expect(service.appSettingsOpened, 0);
  });

  testWidgets('permanently denied location offers the app settings', (
    tester,
  ) async {
    final service = FakeAttendanceCaptureService(
      locationFailure: const AttendanceCaptureException(
        'Izin lokasi ditolak permanen.',
        kind: AttendanceCaptureErrorKind.locationPermissionDeniedForever,
      ),
    );
    await _pumpPage(tester, service);

    await _tapText(tester, 'Absen Masuk');
    await _tapText(tester, 'Buka Pengaturan Aplikasi');
    expect(service.appSettingsOpened, 1);
    expect(service.locationSettingsOpened, 0);
  });

  testWidgets('denied camera offers the app settings in the photo step', (
    tester,
  ) async {
    final service = FakeAttendanceCaptureService(
      photoFailure: const AttendanceCaptureException(
        'Izin kamera test ditolak.',
        kind: AttendanceCaptureErrorKind.cameraPermissionDenied,
      ),
    );
    await _pumpPage(tester, service);

    await _tapText(tester, 'Absen Masuk');
    expect(find.text('Izin kamera test ditolak.'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    expect(find.text('Selesai'), findsOneWidget); // location step
    await _tapText(tester, 'Buka Pengaturan Aplikasi');
    expect(service.appSettingsOpened, 1);
  });

  testWidgets('cancelling the camera is a neutral notice, shown once', (
    tester,
  ) async {
    final service = FakeAttendanceCaptureService(cancelPhoto: true);
    await _pumpPage(tester, service);

    await _tapText(tester, 'Absen Masuk');
    expect(service.photoRequests, 1);
    expect(find.text('Konfirmasi Absen Masuk'), findsNothing);
    expect(
      find.text('Pengambilan foto dibatalkan. Presensi belum dicatat.'),
      findsOneWidget,
    );
    expect(find.text('Gagal'), findsNothing);
    expect(find.text('Absen Masuk'), findsOneWidget);
  });

  testWidgets('manual refresh shows the location without starting capture', (
    tester,
  ) async {
    final service = FakeAttendanceCaptureService();
    await _pumpPage(tester, service);

    // Refresh is offered once a location exists; trigger it via a capture
    // first, then confirm and refresh.
    await _tapText(tester, 'Absen Masuk');
    await _tapText(tester, 'Konfirmasi Absen Masuk');
    await _tapText(tester, 'Perbarui lokasi');
    expect(service.locationRequests, 2);
    expect(service.photoRequests, 1);
  });

  testWidgets('status comes from the server', (tester) async {
    final server = FakeAttendanceService()
      ..today = AttendanceToday(checkIn: DateTime(2026, 12, 6, 7, 5));
    await _pumpPage(tester, FakeAttendanceCaptureService(), server: server);
    expect(find.text('Sudah absen masuk'), findsOneWidget);
    expect(find.text('07:05'), findsOneWidget);
    expect(find.text('Absen Pulang'), findsOneWidget);
    expect(find.text('Absen Masuk'), findsNothing);
  });

  testWidgets('no attendance while the status is unknown; reload works', (
    tester,
  ) async {
    final server = FakeAttendanceService()..loadFailure = _offline;
    await _pumpPage(tester, FakeAttendanceCaptureService(), server: server);
    expect(find.text('Status belum dapat dimuat'), findsOneWidget);
    expect(find.text('Langkah absen masuk'), findsOneWidget);
    expect(find.text(_offline.message), findsOneWidget);
    expect(find.text('Absen Masuk'), findsNothing);

    server.loadFailure = null;
    await _tapText(tester, 'Muat ulang status');
    expect(find.text('Absen Masuk'), findsOneWidget);
  });

  testWidgets('refused: message shown, evidence kept for another try', (
    tester,
  ) async {
    final server = FakeAttendanceService()
      ..sendFailure = const ApiException(
        'Blokir: Anda sedang dalam masa Cuti Tahunan.',
        kind: ApiErrorKind.refused,
      );
    await _pumpPage(tester, FakeAttendanceCaptureService(), server: server);
    await _tapText(tester, 'Absen Masuk');
    await _tapText(tester, 'Konfirmasi Absen Masuk');
    expect(find.text('Belum terkirim'), findsOneWidget);
    expect(find.textContaining('Blokir: Anda sedang'), findsOneWidget);
    expect(find.text('Belum absen masuk'), findsOneWidget);

    server.sendFailure = null;
    await _tapText(tester, 'Konfirmasi Absen Masuk');
    expect(find.text('Sudah absen masuk'), findsOneWidget);
    expect(find.text('Belum terkirim'), findsNothing);
  });

  testWidgets('answer lost after saving: not sent a second time', (
    tester,
  ) async {
    final server = FakeAttendanceService()
      ..sendFailure = _offline
      ..savesBeforeFailing = true;
    await _pumpPage(tester, FakeAttendanceCaptureService(), server: server);
    await _tapText(tester, 'Absen Masuk');
    await _tapText(tester, 'Konfirmasi Absen Masuk');
    expect(server.sent, ['in']);
    expect(find.text('Sudah absen masuk'), findsOneWidget);
    expect(find.text('Absen Pulang'), findsOneWidget);
  });

  testWidgets('offline while sending: status must load before retrying', (
    tester,
  ) async {
    final server = FakeAttendanceService();
    await _pumpPage(tester, FakeAttendanceCaptureService(), server: server);
    await _tapText(tester, 'Absen Masuk');
    server
      ..sendFailure = _offline
      ..loadFailure = _offline;
    await _tapText(tester, 'Konfirmasi Absen Masuk');
    expect(find.text('Konfirmasi Absen Masuk'), findsNothing);

    server
      ..sendFailure = null
      ..loadFailure = null;
    await _tapText(tester, 'Muat ulang status');
    await _tapText(tester, 'Konfirmasi Absen Masuk');
    expect(server.sent, ['in', 'in']);
    expect(find.text('Sudah absen masuk'), findsOneWidget);
  });

  testWidgets('sending: busy, cannot be pressed twice', (tester) async {
    final server = FakeAttendanceService();
    await _pumpPage(tester, FakeAttendanceCaptureService(), server: server);
    await _tapText(tester, 'Absen Masuk');
    final gate = server.gate = Completer<void>();
    await tester.ensureVisible(find.text('Konfirmasi Absen Masuk'));
    await tester.tap(find.text('Konfirmasi Absen Masuk'));
    await tester.pump();
    expect(find.text('Mengirim presensi…'), findsOneWidget);
    expect(find.text('Mengirim ke server…'), findsOneWidget);
    expect(find.text('Ambil ulang foto dan lokasi'), findsNothing);
    expect(_primaryButton(tester).onPressed, isNull);
    gate.complete();
    await tester.pumpAndSettle();
    expect(server.sent, ['in']);
  });

  testWidgets('expired session offers to sign in again', (tester) async {
    final server = FakeAttendanceService()
      ..loadFailure = const ApiException.signedOut();
    await _pumpPage(tester, FakeAttendanceCaptureService(), server: server);
    expect(find.textContaining('Sesi Anda sudah berakhir'), findsOneWidget);
    await _tapText(tester, 'Login ulang');
    expect(find.text('Halaman login'), findsOneWidget);
  });

  testWidgets('left open overnight: status is reloaded first', (tester) async {
    var now = DateTime(2026, 12, 6, 8, 42);
    final server = FakeAttendanceService();
    final capture = FakeAttendanceCaptureService();
    await _pumpPage(tester, capture, server: server, now: () => now);
    now = DateTime(2026, 12, 7, 7);
    server.today = AttendanceToday(checkIn: DateTime(2026, 12, 7, 6, 50));
    await _tapText(tester, 'Absen Masuk');
    expect(capture.photoRequests, 0);
    expect(find.text('Absen Pulang'), findsOneWidget);
  });

  test('error kinds map to the matching settings screen', () {
    AttendanceSettingsTarget? target(AttendanceCaptureErrorKind kind) =>
        AttendanceCaptureException('x', kind: kind).settingsTarget;

    expect(
      target(AttendanceCaptureErrorKind.locationServiceDisabled),
      AttendanceSettingsTarget.location,
    );
    expect(
      target(AttendanceCaptureErrorKind.locationPermissionDeniedForever),
      AttendanceSettingsTarget.app,
    );
    expect(
      target(AttendanceCaptureErrorKind.cameraPermissionDenied),
      AttendanceSettingsTarget.app,
    );
    expect(target(AttendanceCaptureErrorKind.locationPermissionDenied), isNull);
    expect(target(AttendanceCaptureErrorKind.locationTimeout), isNull);
    expect(target(AttendanceCaptureErrorKind.cameraUnavailable), isNull);
    expect(target(AttendanceCaptureErrorKind.other), isNull);
    expect(const AttendanceCaptureException('x').settingsTarget, isNull);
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
          testWidgets('${platform.name} ${device.name} @ ${scale}x: no '
              'overflow, safe area, buttons not clipped', (tester) async {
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

            // Error state: longest messages + settings action.
            final service = FakeAttendanceCaptureService(
              locationFailure: const AttendanceCaptureException(
                'Izin lokasi ditolak permanen. Aktifkan melalui Pengaturan '
                'aplikasi.',
                kind:
                    AttendanceCaptureErrorKind.locationPermissionDeniedForever,
              ),
            );
            await _pumpPage(tester, service, platform: platform);
            expect(tester.takeException(), isNull);

            // Header content clears the status bar / Dynamic Island.
            expect(
              tester.getTopLeft(find.text('Presensi')).dy,
              greaterThanOrEqualTo(device.top),
            );
            expect(
              tester.getTopLeft(find.byTooltip('Notifikasi')).dy,
              greaterThanOrEqualTo(device.top),
            );
            _expectButtonsNotClipped(tester);
            _expectContentWidthCapped(tester);

            await _tapText(tester, 'Absen Masuk');
            expect(tester.takeException(), isNull);
            expect(find.text('Buka Pengaturan Aplikasi'), findsOneWidget);
            _expectButtonsNotClipped(tester);

            // Evidence awaiting confirmation: tallest state.
            service.locationFailure = null;
            await _tapText(tester, 'Coba lagi');
            expect(tester.takeException(), isNull);
            expect(find.text('Konfirmasi Absen Masuk'), findsOneWidget);
            _expectButtonsNotClipped(tester);

            // The end of the content is reachable.
            await tester.drag(
              find.byType(CustomScrollView),
              const Offset(0, -6000),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            expect(
              tester.getBottomLeft(find.text('Koordinat foto')).dy,
              lessThanOrEqualTo(device.size.height),
            );

            // Completed state.
            await _tapText(tester, 'Konfirmasi Absen Masuk');
            expect(tester.takeException(), isNull);
            _expectButtonsNotClipped(tester);
          });
        }
      }
    }
  });
}

/// Every button is at least 48dp tall and fully contains its label text.
void _expectButtonsNotClipped(WidgetTester tester) {
  final buttons = find.byWidgetPredicate((w) => w is ButtonStyleButton);
  expect(buttons, findsWidgets);
  for (final element in buttons.evaluate()) {
    final buttonRect = tester.getRect(find.byWidget(element.widget));
    expect(buttonRect.height, greaterThanOrEqualTo(48));
    final labels = find.descendant(
      of: find.byWidget(element.widget),
      matching: find.byType(RichText),
    );
    for (final label in labels.evaluate()) {
      // A height-constrained paragraph shrinks to its box while the glyphs
      // still paint beyond it, so compare against the text's own height too.
      final paragraph = label.renderObject! as RenderBox;
      final textHeight = paragraph.getMaxIntrinsicHeight(paragraph.size.width);
      expect(
        paragraph.size.height,
        greaterThanOrEqualTo(textHeight - 0.5),
        reason: 'label text taller than its box (clipped)',
      );
      final labelRect = tester.getRect(find.byWidget(label.widget));
      expect(
        buttonRect.contains(labelRect.topLeft) &&
            buttonRect.contains(labelRect.bottomRight - const Offset(1, 1)),
        isTrue,
        reason: 'label clipped: $labelRect outside $buttonRect',
      );
    }
  }
}

void _expectContentWidthCapped(WidgetTester tester) {
  final card = find.byType(Card).first;
  expect(tester.getSize(card).width, lessThanOrEqualTo(640));
}

class _Device {
  const _Device(this.name, this.size, this.top, this.bottom);
  final String name;
  final Size size;
  final double top;
  final double bottom;
}

const _offline = ApiException(
  'Tidak dapat terhubung (test).',
  kind: ApiErrorKind.noAnswer,
);

/// In-memory server record for one employee.
class FakeAttendanceService implements AttendanceService {
  AttendanceToday today = const AttendanceToday();
  ApiException? loadFailure;
  ApiException? sendFailure;
  bool savesBeforeFailing = false;
  Completer<void>? gate;
  final sent = <String>[];

  @override
  Future<AttendanceToday> getToday() async {
    if (loadFailure case final failure?) throw failure;
    return today;
  }

  @override
  Future<AttendanceToday> checkIn(AttendanceEvidence evidence) =>
      _send('in', AttendanceToday(checkIn: DateTime(2026, 12, 6, 7, 31)));

  @override
  Future<AttendanceToday> checkOut(AttendanceEvidence evidence) => _send(
    'out',
    AttendanceToday(
      checkIn: today.checkIn,
      checkOut: DateTime(2026, 12, 6, 16, 2),
    ),
  );

  Future<AttendanceToday> _send(String kind, AttendanceToday result) async {
    sent.add(kind);
    await gate?.future;
    if (sendFailure == null || savesBeforeFailing) today = result;
    if (sendFailure case final failure?) throw failure;
    return today;
  }
}

class FakeAttendanceCaptureService implements AttendanceCaptureService {
  AttendanceCaptureException? locationFailure;
  final AttendanceCaptureException? photoFailure;
  final bool cancelPhoto;

  double latitude = -6.2;
  int locationRequests = 0;
  int photoRequests = 0;
  int locationSettingsOpened = 0;
  int appSettingsOpened = 0;

  FakeAttendanceCaptureService({
    this.locationFailure,
    this.photoFailure,
    this.cancelPhoto = false,
  });

  @override
  Future<AttendanceLocation> getCurrentLocation() async {
    locationRequests++;
    final failure = locationFailure;
    if (failure != null) throw failure;
    return AttendanceLocation(
      latitude: latitude,
      longitude: 106.816666,
      accuracyMeters: 8,
      recordedAt: DateTime(2026, 12, 5, 9, 30),
    );
  }

  @override
  Future<String?> takePhoto() async {
    photoRequests++;
    final failure = photoFailure;
    if (failure != null) throw failure;
    return cancelPhoto ? null : 'assets/images/profile.jpg';
  }

  @override
  Future<bool> openLocationSettings() async {
    locationSettingsOpened++;
    return true;
  }

  @override
  Future<bool> openAppSettings() async {
    appSettingsOpened++;
    return true;
  }
}
