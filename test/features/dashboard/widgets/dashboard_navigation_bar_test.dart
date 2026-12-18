import 'package:e_presensimobile/features/dashboard/widgets/dashboard_navigation_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _buildNavigationBar({
  required String role,
  int currentIndex = 0,
  ValueChanged<int>? onTap,
}) {
  return MaterialApp(
    home: Scaffold(
      bottomNavigationBar: DashboardNavigationBar(
        currentIndex: currentIndex,
        onTap: onTap ?? (_) {},
        role: role,
      ),
    ),
  );
}

void main() {
  testWidgets('pekerja melihat menu navigasi pekerja', (tester) async {
    await tester.pumpWidget(_buildNavigationBar(role: 'pekerja'));

    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Presensi'), findsOneWidget);
    expect(find.text('Pengajuan'), findsOneWidget);
    expect(find.text('Riwayat'), findsOneWidget);
    expect(find.text('Validasi'), findsNothing);
  });

  testWidgets('manager dan pengawas melihat menu sesuai role', (tester) async {
    await tester.pumpWidget(_buildNavigationBar(role: 'manager'));

    expect(find.text('Pengajuan'), findsOneWidget);
    expect(find.text('Riwayat'), findsOneWidget);
    expect(find.text('Validasi'), findsNothing);

    await tester.pumpWidget(_buildNavigationBar(role: ' PENGAWAS '));

    expect(find.text('Validasi'), findsOneWidget);
    expect(find.text('Riwayat'), findsOneWidget);
    expect(find.text('Pengajuan'), findsNothing);
  });

  testWidgets('ikon Pengajuan manager sama dengan pekerja', (tester) async {
    for (final role in ['manager', 'pekerja']) {
      await tester.pumpWidget(_buildNavigationBar(role: role));
      expect(find.byIcon(Icons.assignment_outlined), findsOneWidget);
      expect(find.byIcon(Icons.analytics_outlined), findsNothing);
    }
    // Pengawas list unchanged.
    await tester.pumpWidget(_buildNavigationBar(role: 'pengawas'));
    expect(find.byIcon(Icons.fact_check_outlined), findsOneWidget);
    expect(find.byIcon(Icons.assignment_outlined), findsNothing);
  });

  testWidgets('indeks di luar rentang dibatasi dan tap diteruskan', (
    tester,
  ) async {
    var tappedIndex = -1;
    await tester.pumpWidget(
      _buildNavigationBar(
        role: 'pekerja',
        currentIndex: 99,
        onTap: (index) => tappedIndex = index,
      ),
    );

    expect(
      tester
          .widget<DashboardNavigationBar>(find.byType(DashboardNavigationBar))
          .selectedIndex,
      0,
    );

    await tester.tap(find.text('Pengajuan'));
    expect(tappedIndex, 2);
  });
}
