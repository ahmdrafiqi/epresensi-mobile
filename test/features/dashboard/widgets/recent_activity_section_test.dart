import 'package:e_presensimobile/app/theme/app_theme.dart';
import 'package:e_presensimobile/features/dashboard/widgets/recent_activity_section.dart';
import 'package:e_presensimobile/features/history/data/history_service.dart';
import 'package:e_presensimobile/features/history/models/attendance_history.dart';
import 'package:e_presensimobile/features/history/models/history_period.dart';
import 'package:e_presensimobile/features/history/widgets/history_day_card.dart';
import 'package:e_presensimobile/shared/data/api_client.dart';
import 'package:e_presensimobile/shared/widgets/staggered_entrance_list.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

class _FakeService implements HistoryService {
  int count;
  ApiException? error;
  final ranges = <HistoryDateRange>[];

  _FakeService({this.count = 0, this.error});

  @override
  Future<AttendanceHistory> getHistory(HistoryDateRange range) async {
    ranges.add(range);
    if (error case final error?) throw error;
    return AttendanceHistory(
      summary: const HistorySummary(),
      days: [
        for (var i = 0; i < count; i++)
          HistoryDay(
            date: DateTime(2026, 12, 18 - i),
            status: HistoryStatus.late,
            label: 'Terlambat (10m), Pulang Cepat',
            checkIn: DateTime(2026, 12, 18 - i, 7, 40),
            checkOut: DateTime(2026, 12, 18 - i, 15, 2),
          ),
      ],
    );
  }
}

Future<void> _pump(
  WidgetTester tester,
  _FakeService service, {
  int token = 0,
  TargetPlatform platform = TargetPlatform.android,
  VoidCallback? onSeeAll,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.lightTheme.copyWith(platform: platform),
      home: Scaffold(
        body: StaggeredTabActivationScope(
          activationToken: token,
          child: SingleChildScrollView(
            child: RecentActivitySection(
              onSeeAllTap: onSeeAll ?? () {},
              service: service,
              now: () => DateTime(2026, 12, 19, 9),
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

  testWidgets('shows the five latest days of the last 30', (tester) async {
    final service = _FakeService(count: 8);
    var opened = 0;
    await _pump(tester, service, onSeeAll: () => opened++);
    expect(
      service.ranges.single,
      HistoryDateRange(DateTime(2026, 11, 20), DateTime(2026, 12, 19)),
    );
    expect(find.byType(HistoryDayCard), findsNWidgets(5));
    expect(find.text('Jumat, 18 Desember 2026'), findsOneWidget);
    await tester.tap(find.text('Lihat Semua'));
    expect(opened, 1);
  });

  testWidgets('empty: no rows and no link', (tester) async {
    await _pump(tester, _FakeService());
    expect(find.text('Belum ada aktivitas'), findsOneWidget);
    expect(find.text('Lihat Semua'), findsNothing);
  });

  testWidgets('error: server message and retry', (tester) async {
    final service = _FakeService(
      count: 1,
      error: const ApiException(
        'Layanan ini belum tersedia di server.',
        kind: ApiErrorKind.noAnswer,
      ),
    );
    await _pump(tester, service);
    expect(find.text('Layanan ini belum tersedia di server.'), findsOneWidget);
    expect(find.text('Belum ada aktivitas'), findsNothing);
    service.error = null;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.byType(HistoryDayCard), findsOneWidget);
  });

  testWidgets('ended session offers a new login', (tester) async {
    await _pump(tester, _FakeService(error: const ApiException.signedOut()));
    expect(find.text('Login ulang'), findsOneWidget);
  });

  testWidgets('loads again when Beranda is opened again', (tester) async {
    final service = _FakeService();
    await _pump(tester, service);
    service.count = 1;
    await _pump(tester, service, token: 1);
    expect(service.ranges, hasLength(2));
    expect(find.byType(HistoryDayCard), findsOneWidget);
  });

  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    testWidgets('rows fit 320dp at 3x on ${platform.name}', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 3;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await _pump(tester, _FakeService(count: 2), platform: platform);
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
    });
  }
}
