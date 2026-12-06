import 'package:e_presensimobile/app/theme/app_colors.dart';
import 'package:e_presensimobile/app/theme/app_theme.dart';
import 'package:e_presensimobile/features/attendance/data/attendance_capture_service.dart';
import 'package:e_presensimobile/features/attendance/models/attendance_capture.dart';
import 'package:e_presensimobile/features/attendance/views/attendance_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

const _localOnlyNotice =
    'Waktu dan lokasi berasal dari perangkat. Data presensi hanya tersimpan '
    'di perangkat ini dan belum dikirim ke server.';

Future<void> _pumpPage(
  WidgetTester tester,
  FakeAttendanceCaptureService service, {
  TargetPlatform? platform,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: platform == null
          ? AppTheme.lightTheme
          : AppTheme.lightTheme.copyWith(platform: platform),
      home: Scaffold(
        body: AttendancePage(
          captureService: service,
          now: () => DateTime(2026, 12, 6, 8, 42),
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
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('initial state: status, steps and local-only notice, no '
      'sample data', (tester) async {
    await _pumpPage(tester, FakeAttendanceCaptureService());

    final header = tester.widget<SliverAppBar>(find.byType(SliverAppBar));
    expect(header.backgroundColor, AppColors.primaryRed);
    expect(find.byTooltip('Notifikasi'), findsOneWidget);

    expect(find.text('Presensi hari ini'), findsOneWidget);
    expect(find.text('Minggu, 6 Desember 2026'), findsOneWidget);
    expect(find.text('08:42'), findsOneWidget);
    expect(find.text('Belum absen masuk'), findsOneWidget);
    expect(find.text('--:--'), findsNWidgets(2));
    expect(find.text(_localOnlyNotice), findsOneWidget);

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
    expect(find.text('Absen masuk belum terkirim'), findsOneWidget);
    expect(
      find.text(
        'Absen masuk tersimpan di perangkat. Data belum dikirim ke server.',
      ),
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
    expect(find.text('Presensi tersimpan di perangkat'), findsOneWidget);
    expect(find.text('--:--'), findsNothing);
    expect(find.text('Presensi hari ini selesai'), findsOneWidget);
    expect(_primaryButton(tester).onPressed, isNull);
    expect(find.text(_localOnlyNotice), findsOneWidget);
  });

  testWidgets('screen reader: each step reads with its own details, the '
      'local-only notice is a separate node', (tester) async {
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
    expect(find.bySemanticsLabel(_localOnlyNotice), findsOneWidget);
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

class FakeAttendanceCaptureService implements AttendanceCaptureService {
  AttendanceCaptureException? locationFailure;
  final AttendanceCaptureException? photoFailure;
  final bool cancelPhoto;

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
      latitude: -6.2,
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
