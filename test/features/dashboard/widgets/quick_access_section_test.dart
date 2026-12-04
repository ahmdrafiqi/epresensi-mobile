import 'package:e_presensimobile/app/theme/app_colors.dart';
import 'package:e_presensimobile/features/dashboard/widgets/quick_access_section.dart';
import 'package:e_presensimobile/shared/widgets/quick_access_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('renders four quick actions in one equal-column row', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var attendanceTaps = 0;
    var requestTaps = 0;
    var historyTaps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: QuickAccessSection(
                  onNavigateToAttendance: () => attendanceTaps++,
                  onNavigateToRequests: () => requestTaps++,
                  onNavigateToHistory: () => historyTaps++,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Akses Cepat'), findsOneWidget);
    expect(find.text('Absensi'), findsOneWidget);
    expect(find.text('Cuti'), findsOneWidget);
    expect(find.text('Lembur'), findsOneWidget);
    expect(find.text('Riwayat'), findsOneWidget);
    expect(find.text('Absen Masuk'), findsNothing);
    expect(find.text('Ajukan Cuti'), findsNothing);

    final buttons = tester
        .widgetList<QuickAccessButton>(find.byType(QuickAccessButton))
        .toList();
    expect(buttons, hasLength(4));
    expect(buttons.map((button) => button.iconColor), [
      AppColors.attendanceOrange,
      AppColors.leaveGreen,
      AppColors.overtimeBlue,
      AppColors.primaryRed,
    ]);
    expect(buttons.map((button) => button.iconBackgroundColor), [
      AppColors.attendanceOrangeSoft,
      AppColors.leaveGreenSoft,
      AppColors.overtimeBlueSoft,
      AppColors.historyRedSoft,
    ]);
    expect(
      find.descendant(
        of: find.byType(QuickAccessButton),
        matching: find.byWidgetPredicate(
          (widget) => widget is Material && widget.color == AppColors.card,
        ),
      ),
      findsNothing,
    );
    final firstButton = find.byType(QuickAccessButton).first;
    final iconContainer = find.descendant(
      of: firstButton,
      matching: find.byType(Container),
    );
    expect(tester.getSize(iconContainer), const Size(52, 52));
    final iconDecoration =
        tester.widget<Container>(iconContainer).decoration as BoxDecoration;
    expect(iconDecoration.shape, BoxShape.rectangle);
    expect(iconDecoration.borderRadius, BorderRadius.circular(18));

    final actionRows = tester
        .widgetList<Row>(
          find.descendant(
            of: find.byType(QuickAccessSection),
            matching: find.byType(Row),
          ),
        )
        .where((row) => row.children.whereType<Expanded>().length == 4)
        .toList();
    expect(actionRows, hasLength(1));
    final columns = actionRows.single.children.whereType<Expanded>().toList();
    expect(columns, hasLength(4));
    expect(columns.map((column) => column.flex), everyElement(1));
    expect(tester.takeException(), isNull);

    final firstTapArea = tester.getRect(
      find.descendant(of: firstButton, matching: find.byType(InkWell)),
    );
    await tester.tapAt(firstTapArea.bottomLeft + const Offset(4, -4));
    await tester.tap(find.text('Cuti'));
    await tester.tap(find.text('Lembur'));
    await tester.tap(find.text('Riwayat'));
    expect(attendanceTaps, 1);
    expect(requestTaps, 2);
    expect(historyTaps, 1);
  });
}
