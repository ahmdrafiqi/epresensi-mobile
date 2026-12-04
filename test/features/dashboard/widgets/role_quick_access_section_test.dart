import 'package:e_presensimobile/features/dashboard/widgets/inspector_validation_section.dart';
import 'package:e_presensimobile/features/dashboard/widgets/manager_approval_section.dart';
import 'package:e_presensimobile/shared/widgets/quick_access_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('pengawas uses worker quick-access tiles on a compact screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: CustomScrollView(
            slivers: [SliverToBoxAdapter(child: InspectorQuickAccessSection())],
          ),
        ),
      ),
    );

    expect(find.text('Akses Cepat'), findsOneWidget);
    expect(find.byType(QuickAccessButton), findsNWidgets(4));
    expect(find.text('Lembur'), findsOneWidget);
    expect(find.text('Dinas'), findsOneWidget);
    expect(find.text('Cuti'), findsOneWidget);
    expect(find.text('Izin'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Lembur'));
    await tester.pump();
    expect(find.text('Validasi belum terhubung ke server.'), findsOneWidget);
  });

  testWidgets('manager uses worker quick-access tiles for approval shortcuts', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: CustomScrollView(
            slivers: [SliverToBoxAdapter(child: ManagerQuickAccessSection())],
          ),
        ),
      ),
    );

    expect(find.text('Akses Cepat'), findsOneWidget);
    expect(find.byType(QuickAccessButton), findsNWidgets(2));
    expect(find.text('Approval Cuti'), findsOneWidget);
    expect(find.text('Approval Izin'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Approval Izin'));
    await tester.pump();
    expect(find.text('Approval belum terhubung ke server.'), findsOneWidget);
  });
}
