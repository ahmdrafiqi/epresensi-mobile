import 'dart:async';

import 'package:e_presensimobile/features/dashboard/data/dashboard_summary_service.dart';
import 'package:e_presensimobile/features/dashboard/widgets/attendance_summary.dart';
import 'package:e_presensimobile/shared/data/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeService implements DashboardSummaryService {
  DashboardSummary summary;
  ApiException? failure;
  Completer<void>? gate;

  _FakeService([this.summary = const DashboardSummary()]);

  @override
  Future<DashboardSummary> getSummary() async {
    await gate?.future;
    if (failure case final failure?) throw failure;
    return summary;
  }
}

final _full = DashboardSummary(
  attendanceRatio: 95.5,
  annualLeaveRemaining: 9,
  lastAttendance: DateTime(2026, 12, 15, 7, 20),
);

Future<void> _pump(WidgetTester tester, _FakeService service) =>
    tester.pumpWidget(
      MaterialApp(
        routes: {'/login': (_) => const Text('Halaman login')},
        home: Scaffold(
          body: ListView(children: [AttendanceSummary(service: service)]),
        ),
      ),
    );

void main() {
  testWidgets('values from the server; Lembur has no source yet', (
    tester,
  ) async {
    await _pump(tester, _FakeService(_full));
    await tester.pumpAndSettle();
    expect(find.text('95,5%'), findsOneWidget);
    expect(find.text('9 hari'), findsOneWidget);
    expect(find.text('15 Des, 07:20'), findsOneWidget);
    expect(find.text('—'), findsOneWidget);
    expect(find.bySemanticsLabel('Lembur, belum tersedia'), findsOneWidget);
  });

  testWidgets('no quota left is 0 hari, unknown is a dash', (tester) async {
    await _pump(
      tester,
      _FakeService(const DashboardSummary(annualLeaveRemaining: 0)),
    );
    await tester.pumpAndSettle();
    expect(find.text('0 hari'), findsOneWidget);
    expect(find.text('—'), findsNWidgets(3));
  });

  testWidgets('loading shows no values; an error can be retried', (
    tester,
  ) async {
    final service = _FakeService(_full)
      ..gate = Completer<void>()
      ..failure = const ApiException('Offline.', kind: ApiErrorKind.noAnswer);
    await _pump(tester, service);
    expect(find.text('Memuat ringkasan…'), findsOneWidget);
    expect(find.text('—'), findsNothing);

    service.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Ringkasan gagal dimuat. Offline.'), findsOneWidget);
    expect(find.text('—'), findsNWidgets(4));

    service.failure = null;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('9 hari'), findsOneWidget);
    expect(find.textContaining('gagal'), findsNothing);
  });

  testWidgets('an expired session offers to sign in again', (tester) async {
    await _pump(
      tester,
      _FakeService()..failure = const ApiException.signedOut(),
    );
    await tester.pumpAndSettle();
    expect(find.text('Login ulang'), findsOneWidget);
    expect(find.text('Coba lagi'), findsNothing);
  });

  for (final scale in [1.0, 2.0, 3.0]) {
    testWidgets('fits a 320 dp phone at ${scale}x text', (tester) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await _pump(tester, _FakeService(_full));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, -2000));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
