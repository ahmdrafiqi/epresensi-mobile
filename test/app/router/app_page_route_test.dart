import 'package:e_presensimobile/app/router/app_page_route.dart';
import 'package:e_presensimobile/app/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('push route uses slide and fade transitions for 280ms', (
    tester,
  ) async {
    late AppPageRoute<void> pushedRoute;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Builder(
          builder: (context) => Scaffold(
            body: const Text('Halaman awal'),
            floatingActionButton: FloatingActionButton(
              onPressed: () {
                pushedRoute = AppPageRoute<void>(
                  builder: (_) => const Scaffold(body: Text('Halaman baru')),
                );
                Navigator.of(context).push<void>(pushedRoute);
              },
              child: const Icon(Icons.arrow_forward),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    expect(pushedRoute.transitionDuration, const Duration(milliseconds: 280));
    expect(
      pushedRoute.reverseTransitionDuration,
      const Duration(milliseconds: 280),
    );
    expect(pushedRoute.isCurrent, isTrue);
    expect(find.text('Halaman baru'), findsOneWidget);

    final slide = tester.widget<SlideTransition>(
      find.ancestor(
        of: find.text('Halaman baru'),
        matching: find.byType(SlideTransition),
      ),
    );
    final fade = tester.widget<FadeTransition>(
      find.ancestor(
        of: find.text('Halaman baru'),
        matching: find.byType(FadeTransition),
      ),
    );
    expect(slide.position.value.dy, greaterThan(0));
    expect(fade.opacity.value, lessThan(1));

    await tester.pumpAndSettle();
    expect(slide.position.value.dy, 0);
    expect(fade.opacity.value, 1);
  });
}
