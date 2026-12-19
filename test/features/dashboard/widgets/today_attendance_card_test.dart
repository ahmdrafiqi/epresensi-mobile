import 'package:e_presensimobile/app/theme/app_theme.dart';
import 'package:e_presensimobile/features/attendance/data/attendance_service.dart';
import 'package:e_presensimobile/features/attendance/models/attendance_capture.dart';
import 'package:e_presensimobile/features/attendance/models/attendance_today.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/today_attendance_card.dart';
import 'package:e_presensimobile/shared/data/api_client.dart';
import 'package:e_presensimobile/shared/widgets/staggered_entrance_list.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

class _FakeService implements AttendanceService {
  AttendanceToday today;
  ApiException? error;
  int calls = 0;

  _FakeService({this.today = const AttendanceToday(), this.error});

  @override
  Future<AttendanceToday> getToday() async {
    calls++;
    if (error case final error?) throw error;
    return today;
  }

  @override
  Future<AttendanceToday> checkIn(AttendanceEvidence evidence) =>
      throw StateError('never from Beranda');

  @override
  Future<AttendanceToday> checkOut(AttendanceEvidence evidence) =>
      throw StateError('never from Beranda');
}

final _in = DateTime(2026, 12, 19, 7, 5);
final _out = DateTime(2026, 12, 19, 16, 2);

Future<void> _pump(
  WidgetTester tester,
  _FakeService? service, {
  int token = 0,
  String? nopek = '0123',
  TargetPlatform platform = TargetPlatform.android,
  DateTime Function()? now,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.lightTheme.copyWith(platform: platform),
      home: Scaffold(
        body: StaggeredTabActivationScope(
          activationToken: token,
          child: SingleChildScrollView(
            child: TodayAttendanceCard(
              nopek: nopek,
              service: service,
              onOpenAttendance: () {},
              now: now ?? () => DateTime(2026, 12, 19, 17),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('shows the status and times of the server', (tester) async {
    final cases = {
      'Belum absen masuk': (const AttendanceToday(), <String>[]),
      'Sudah absen masuk': (AttendanceToday(checkIn: _in), ['07:05']),
      'Sudah absen pulang': (
        AttendanceToday(checkIn: _in, checkOut: _out),
        ['07:05', '16:02'],
      ),
    };
    for (final MapEntry(key: label, value: (today, times)) in cases.entries) {
      await tester.pumpWidget(const SizedBox());
      await _pump(tester, _FakeService(today: today));
      expect(find.text(label), findsOneWidget);
      for (final time in times) {
        expect(find.text(time), findsOneWidget, reason: label);
      }
      expect(find.text('--:--'), findsNWidgets(2 - times.length));
      expect(find.text('Buka Presensi'), findsOneWidget);
    }
  });

  testWidgets('error: reason and retry', (tester) async {
    final service = _FakeService(
      error: const ApiException(
        'Layanan ini belum tersedia di server.',
        kind: ApiErrorKind.noAnswer,
      ),
    );
    await _pump(tester, service);
    expect(find.text('Status belum dapat dimuat'), findsOneWidget);
    expect(find.text('Layanan ini belum tersedia di server.'), findsOneWidget);
    expect(find.text('Belum absen masuk'), findsNothing);
    service.error = null;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Belum absen masuk'), findsOneWidget);
  });

  testWidgets('account without NOPEK: explained, no pointless retry', (
    tester,
  ) async {
    await _pump(tester, null, nopek: null);
    expect(find.textContaining('belum memiliki NOPEK'), findsOneWidget);
    expect(find.text('Coba lagi'), findsNothing);
  });

  testWidgets('loads again when Beranda is opened again', (tester) async {
    final service = _FakeService();
    await _pump(tester, service);
    service.today = AttendanceToday(checkIn: _in);
    await _pump(tester, service, token: 1);
    expect(service.calls, 2);
    expect(find.text('Sudah absen masuk'), findsOneWidget);
  });

  testWidgets('loads again after midnight', (tester) async {
    var now = DateTime(2026, 12, 19, 23, 59, 30);
    final service = _FakeService(
      today: AttendanceToday(checkIn: _in, checkOut: _out),
    );
    await _pump(tester, service, now: () => now);
    expect(find.text('Sudah absen pulang'), findsOneWidget);
    service.today = const AttendanceToday();
    now = DateTime(2026, 12, 20);
    await tester.pump(const Duration(seconds: 30));
    await tester.pumpAndSettle();
    expect(service.calls, 2);
    expect(find.text('Minggu, 20 Desember 2026'), findsOneWidget);
    expect(find.text('Belum absen masuk'), findsOneWidget);
  });

  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    testWidgets('fits 320dp at 3x on ${platform.name}', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 3;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      for (final service in [
        _FakeService(
          today: AttendanceToday(checkIn: _in, checkOut: _out),
        ),
        _FakeService(error: const ApiException.signedOut()),
      ]) {
        await tester.pumpWidget(const SizedBox());
        await _pump(tester, service, platform: platform);
        expect(tester.takeException(), isNull);
        for (final element in find.byType(RichText).evaluate()) {
          final text = element.renderObject! as RenderParagraph;
          expect(
            text.size.height,
            greaterThanOrEqualTo(
              text.getMaxIntrinsicHeight(text.size.width) - 0.5,
            ),
            reason: text.text.toPlainText(),
          );
        }
      }
    });
  }
}
