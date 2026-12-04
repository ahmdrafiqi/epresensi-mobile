import 'package:e_presensimobile/shared/widgets/staggered_entrance_list.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('items enter one at a time with fade and upward slide', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: StaggeredEntranceList(
          key: ValueKey('staggered'),
          children: [Text('Pertama'), Text('Kedua')],
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 30));

    final firstFade = tester.widgetList<FadeTransition>(
      find.descendant(
        of: find.byKey(const ValueKey('staggered')),
        matching: find.byType(FadeTransition),
      ),
    );
    final firstSlide = tester.widgetList<SlideTransition>(
      find.descendant(
        of: find.byKey(const ValueKey('staggered')),
        matching: find.byType(SlideTransition),
      ),
    );
    expect(firstFade.first.opacity.value, greaterThan(0));
    expect(firstFade.first.opacity.value, lessThan(1));
    expect(firstSlide.first.position.value.dy, greaterThan(0));
    expect(firstSlide.first.position.value.dy, lessThan(0.08));
    expect(firstFade.last.opacity.value, 0);
    expect(firstSlide.last.position.value.dy, 0.08);

    await tester.pump(const Duration(milliseconds: 70));
    final secondFade = tester.widgetList<FadeTransition>(
      find.descendant(
        of: find.byKey(const ValueKey('staggered')),
        matching: find.byType(FadeTransition),
      ),
    );
    expect(secondFade.last.opacity.value, greaterThan(0));

    await tester.pumpAndSettle();
    final settledSlides = tester.widgetList<SlideTransition>(
      find.descendant(
        of: find.byKey(const ValueKey('staggered')),
        matching: find.byType(SlideTransition),
      ),
    );
    expect(settledSlides.first.position.value, Offset.zero);
    expect(settledSlides.last.position.value, Offset.zero);
  });
}
