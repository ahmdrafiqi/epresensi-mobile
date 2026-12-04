import 'package:e_presensimobile/features/dashboard/widgets/dashboard_section_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('empty state explains that dashboard data is unavailable', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: DashboardSectionState(
            status: DashboardSectionStatus.empty,
            title: 'Ringkasan belum tersedia',
            message: 'Data akan tampil setelah tersedia.',
          ),
        ),
      ),
    );

    expect(find.text('Ringkasan belum tersedia'), findsOneWidget);
    expect(find.text('Data akan tampil setelah tersedia.'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('loading state shows progress without retry action', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: DashboardSectionState(
            status: DashboardSectionStatus.loading,
            title: 'Memuat ringkasan',
            message: 'Mohon tunggu sebentar.',
          ),
        ),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Memuat ringkasan'), findsOneWidget);
    expect(find.text('Coba lagi'), findsNothing);
  });

  testWidgets('error state exposes retry action', (tester) async {
    var retryCount = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DashboardSectionState(
            status: DashboardSectionStatus.error,
            title: 'Data gagal dimuat',
            message: 'Periksa koneksi.',
            onRetry: () => retryCount++,
          ),
        ),
      ),
    );

    expect(find.text('Data gagal dimuat'), findsOneWidget);
    await tester.tap(find.text('Coba lagi'));
    expect(retryCount, 1);
  });
}
