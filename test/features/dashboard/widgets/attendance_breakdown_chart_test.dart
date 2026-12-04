import 'package:e_presensimobile/features/dashboard/widgets/attendance_breakdown_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows attendance categories without inventing counts', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: AttendanceBreakdownChart())),
    );

    expect(find.text('Kehadiran Karyawan'), findsOneWidget);
    expect(find.text('Hadir tepat waktu'), findsOneWidget);
    expect(find.text('Terlambat'), findsOneWidget);
    expect(find.text('Tidak hadir'), findsOneWidget);
    expect(
      find.text('Grafik akan terisi setelah data API tersedia.'),
      findsOneWidget,
    );
    expect(find.text('—'), findsNWidgets(4));
    expect(tester.takeException(), isNull);
  });

  testWidgets('renders pie totals and legend values when supplied', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AttendanceBreakdownChart(
            onTimeCount: 12,
            lateCount: 3,
            absentCount: 5,
          ),
        ),
      ),
    );

    expect(find.text('20'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('5'), findsOneWidget);
    expect(
      find.text('Grafik akan terisi setelah data API tersedia.'),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });
}
