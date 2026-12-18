import 'package:e_presensimobile/features/dashboard/widgets/dashboard_navigation_bar.dart';
import 'package:e_presensimobile/app/router/app_page_route.dart';
import 'package:e_presensimobile/app/theme/app_theme.dart';
import 'package:e_presensimobile/features/dashboard/views/dashboard_pekerja.dart';
import 'package:e_presensimobile/features/notifications/views/notifications_page.dart';
import 'package:e_presensimobile/shared/models/user_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

const _user = UserModel(
  id: 1,
  email: 'pekerja@example.com',
  name: 'Pekerja',
  role: 'pekerja',
);

Future<void> _pumpDashboard(WidgetTester tester, TargetPlatform platform) {
  return tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.lightTheme.copyWith(platform: platform),
      home: const DashboardPekerja(user: _user),
    ),
  );
}

Future<void> _openNotifications(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Notifikasi'));
  await tester.pumpAndSettle();
  expect(find.byType(NotificationsPage), findsOneWidget);
}

int? _selectedTab(WidgetTester tester) => tester
    .widget<DashboardNavigationBar>(find.byType(DashboardNavigationBar))
    .selectedIndex;

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('Android system back pops a pushed page', (tester) async {
    await _pumpDashboard(tester, TargetPlatform.android);
    await _openNotifications(tester);

    final handled = await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(handled, isTrue);
    expect(find.byType(NotificationsPage), findsNothing);
    expect(find.text('Presensi hari ini'), findsOneWidget);
  });

  testWidgets('iOS edge swipe pops a pushed page', (tester) async {
    await _pumpDashboard(tester, TargetPlatform.iOS);
    await _openNotifications(tester);

    final gesture = await tester.startGesture(const Offset(5, 300));
    for (var i = 0; i < 12; i++) {
      await gesture.moveBy(const Offset(50, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
    await tester.pumpAndSettle();

    expect(find.byType(NotificationsPage), findsNothing);
    expect(find.text('Presensi hari ini'), findsOneWidget);
  });

  testWidgets('Android back returns to Beranda first, then leaves the app', (
    tester,
  ) async {
    final calls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        calls.add(call);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    await _pumpDashboard(tester, TargetPlatform.android);
    await tester.tap(
      find.descendant(
        of: find.byType(DashboardNavigationBar),
        matching: find.text('Riwayat'),
      ),
    );
    await tester.pumpAndSettle();
    expect(_selectedTab(tester), 3);

    // First back: switch to Beranda, stay in the app.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(_selectedTab(tester), 0);
    expect(find.text('Presensi hari ini'), findsOneWidget);
    expect(calls.map((c) => c.method), isNot(contains('SystemNavigator.pop')));

    // Second back on Beranda: leave the app.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(calls.map((c) => c.method), contains('SystemNavigator.pop'));
  });

  testWidgets('back on a pushed page still closes only that page', (
    tester,
  ) async {
    await _pumpDashboard(tester, TargetPlatform.android);
    await tester.tap(
      find.descendant(
        of: find.byType(DashboardNavigationBar),
        matching: find.text('Riwayat'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Notifikasi').first);
    await tester.pumpAndSettle();
    expect(find.byType(NotificationsPage), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(NotificationsPage), findsNothing);
    expect(_selectedTab(tester), 3);
  });
  testWidgets('custom route keeps its 280ms duration', (tester) async {
    final route = AppPageRoute<void>(builder: (_) => const SizedBox());
    expect(route.transitionDuration, const Duration(milliseconds: 280));
  });
}
