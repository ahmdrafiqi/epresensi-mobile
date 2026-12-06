import 'package:e_presensimobile/app/theme/app_theme.dart';
import 'package:e_presensimobile/shared/widgets/adaptive_dialog.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

/// Opens the dialog; the returned list receives the dialog result.
Future<List<bool>> _openDialog(
  WidgetTester tester,
  TargetPlatform platform,
) async {
  final results = <bool>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.lightTheme.copyWith(platform: platform),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () async {
                results.add(
                  await showAppConfirmDialog(
                    context,
                    title: 'Tolak pengajuan?',
                    message: 'Pengajuan akan ditandai ditolak.',
                    confirmLabel: 'Tolak',
                    destructive: true,
                  ),
                );
              },
              child: const Text('buka'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('buka'));
  await tester.pumpAndSettle();
  return results;
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('iOS shows a Cupertino alert and confirm returns true', (
    tester,
  ) async {
    final results = await _openDialog(tester, TargetPlatform.iOS);

    expect(find.byType(CupertinoAlertDialog), findsOneWidget);
    expect(find.byType(CupertinoDialogAction), findsNWidgets(2));

    await tester.tap(find.text('Tolak'));
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoAlertDialog), findsNothing);
    expect(results, [true]);
  });

  testWidgets('Android shows a Material dialog and cancel closes it', (
    tester,
  ) async {
    final results = await _openDialog(tester, TargetPlatform.android);

    expect(find.byType(CupertinoAlertDialog), findsNothing);
    expect(find.byType(Dialog), findsOneWidget);
    expect(find.byType(FilledButton), findsOneWidget);

    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
    expect(results, [false]);
  });

  test('iOS theme uses the Cupertino page transition (swipe-back)', () {
    final builders = AppTheme.lightTheme.pageTransitionsTheme.builders;

    expect(
      builders[TargetPlatform.iOS],
      isA<CupertinoPageTransitionsBuilder>(),
    );
    expect(
      builders[TargetPlatform.android],
      isNot(isA<CupertinoPageTransitionsBuilder>()),
    );
  });
}
