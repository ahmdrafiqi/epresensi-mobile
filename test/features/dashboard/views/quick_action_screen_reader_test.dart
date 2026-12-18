import 'package:e_presensimobile/features/dashboard/widgets/dashboard_navigation_bar.dart';
import 'package:e_presensimobile/app/theme/app_theme.dart';
import 'package:e_presensimobile/features/attendance/views/attendance_page.dart';
import 'package:e_presensimobile/features/dashboard/views/dashboard_manager.dart';
import 'package:e_presensimobile/features/dashboard/views/dashboard_pekerja.dart';
import 'package:e_presensimobile/features/dashboard/views/dashboard_pengawas.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/employee_home_view.dart';
import 'package:e_presensimobile/features/dashboard/widgets/manager/manager_home_view.dart';
import 'package:e_presensimobile/features/dashboard/widgets/pengawas/pengawas_home_view.dart';
import 'package:e_presensimobile/features/dashboard/widgets/quick_access_section.dart';
import 'package:e_presensimobile/features/history/views/history_page.dart';
import 'package:e_presensimobile/features/requests/views/submission_page.dart';
import 'package:e_presensimobile/shared/models/user_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

/// Activates the Akses Cepat tiles the way TalkBack / VoiceOver do (a
/// semantics tap action, not a pointer tap) on each role's dashboard.
class _Role {
  const _Role(this.name, this.dashboard, this.home, this.tiles);
  final String name;
  final Widget dashboard;
  final Type home;
  final Map<String, (int, Type)> tiles;
}

const _pekerja = UserModel(
  id: 1,
  email: 'pekerja@example.com',
  name: 'Muhammad Rafiqi Pratama',
  role: 'pekerja',
  position: 'Operator Lapangan',
  nopek: '123456',
);

const _manager = UserModel(
  id: 2,
  email: 'manager@example.com',
  name: 'Siti Rahmawati',
  role: 'manager',
  position: 'Manager Operasional',
  nopek: '765432',
);

const _pengawas = UserModel(
  id: 3,
  email: 'pengawas@example.com',
  name: 'Andi Wijaya',
  role: 'pengawas',
  position: 'Pengawas Lapangan',
  nopek: '345678',
);

const _requestTiles = <String, (int, Type)>{
  'Absensi': (1, AttendancePage),
  'Cuti': (2, SubmissionPage),
  'Izin': (2, SubmissionPage),
  'Riwayat': (3, HistoryPage),
};

final _roles = [
  const _Role(
    'Pekerja',
    DashboardPekerja(user: _pekerja),
    EmployeeHomeView,
    _requestTiles,
  ),
  const _Role(
    'Manager',
    DashboardManager(user: _manager),
    ManagerHomeView,
    _requestTiles,
  ),
  const _Role(
    'Pengawas',
    DashboardPengawas(user: _pengawas),
    PengawasHomeView,
    {'Absensi': (1, AttendancePage), 'Riwayat': (3, HistoryPage)},
  ),
];

int _selectedTab(WidgetTester tester) => tester
    .widget<DashboardNavigationBar>(find.byType(DashboardNavigationBar))
    .selectedIndex;

/// Performs the screen reader's activation (double tap) on [finder]'s node.
Future<void> _screenReaderTap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  final node = tester.getSemantics(finder);
  expect(
    node.getSemanticsData().hasAction(SemanticsAction.tap),
    isTrue,
    reason: 'tile must expose a tap action to the screen reader',
  );
  node.owner!.performAction(node.id, SemanticsAction.tap);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('QuickActionTile: screen-reader tap calls onTap exactly once', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 120,
              child: QuickActionTile(
                icon: Icons.history_rounded,
                label: 'Riwayat',
                onTap: () => calls++,
              ),
            ),
          ),
        ),
      ),
    );

    final tile = find.byType(QuickActionTile);
    expect(
      tester.getSemantics(tile),
      isSemantics(label: 'Riwayat', isButton: true, hasTapAction: true),
    );
    await _screenReaderTap(tester, tile);
    expect(calls, 1);

    // A pointer tap still calls it once too (no double invocation).
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(calls, 2);

    final size = tester.getSize(tile);
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
    semantics.dispose();
  });

  for (final role in _roles) {
    testWidgets('${role.name}: screen-reader tap on each quick action opens '
        'the right tab', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: role.dashboard),
      );
      await tester.pumpAndSettle();

      for (final MapEntry(key: label, value: (tab, page))
          in role.tiles.entries) {
        expect(_selectedTab(tester), 0, reason: label);
        await _screenReaderTap(
          tester,
          find.descendant(
            of: find.byType(role.home),
            matching: find.bySemanticsLabel(label),
          ),
        );
        expect(_selectedTab(tester), tab, reason: label);
        expect(find.byType(page), findsOneWidget, reason: label);

        await tester.tap(
          find.descendant(
            of: find.byType(DashboardNavigationBar),
            matching: find.text('Beranda'),
          ),
        );
        await tester.pumpAndSettle();
      }
      semantics.dispose();
    });
  }
}
