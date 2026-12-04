import 'package:e_presensimobile/features/dashboard/widgets/attendance_summary.dart';
import 'package:e_presensimobile/features/dashboard/widgets/inspector_summary.dart';
import 'package:e_presensimobile/features/dashboard/widgets/manager_summary.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('summary cards fit a compact phone width for every role', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final summary in const [
      AttendanceSummary(),
      InspectorSummary(),
      ManagerSummary(),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: ListView(children: [summary])),
        ),
      );

      expect(tester.takeException(), isNull);
    }
  });
}
