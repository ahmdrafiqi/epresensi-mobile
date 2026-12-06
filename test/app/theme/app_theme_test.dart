import 'package:e_presensimobile/app/theme/app_colors.dart';
import 'package:e_presensimobile/app/theme/app_status_colors.dart';
import 'package:e_presensimobile/app/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  test('color scheme keeps Pertamina red and navy brand colors', () {
    final scheme = AppTheme.lightTheme.colorScheme;

    expect(scheme.primary, AppColors.primaryRed);
    expect(scheme.secondary, AppColors.primaryNavy);
    expect(AppTheme.lightTheme.scaffoldBackgroundColor, AppColors.background);
  });

  test('status colors are registered as a theme extension', () {
    final status = AppTheme.lightTheme.extension<AppStatusColors>();

    expect(status, isNotNull);
    expect(status!.success, AppColors.statusSuccess);
    expect(status.warning, AppColors.statusWarning);
  });

  test('headings use Lexend and body text uses Source Sans 3', () {
    final textTheme = AppTheme.lightTheme.textTheme;

    expect(textTheme.titleLarge!.fontFamily, startsWith('Lexend'));
    expect(textTheme.headlineSmall!.fontFamily, startsWith('Lexend'));
    expect(textTheme.bodyMedium!.fontFamily, startsWith('SourceSans3'));
    expect(textTheme.labelLarge!.fontFamily, startsWith('SourceSans3'));
    expect(textTheme.bodyLarge!.fontSize, greaterThanOrEqualTo(16));
  });

  test('text and status pairs meet WCAG AA (4.5:1)', () {
    const white = AppColors.card;
    final pairs = <String, (Color, Color)>{
      'onPrimary/primary': (white, AppColors.primaryRed),
      'navy/background': (AppColors.primaryNavy, AppColors.background),
      'textPrimary/white': (AppColors.textPrimary, white),
      'textMuted/background': (AppColors.textMuted, AppColors.background),
      'success/white': (AppColors.statusSuccess, white),
      'warning/white': (AppColors.statusWarning, white),
      'info/white': (AppColors.statusInfo, white),
      'error/white': (AppColors.statusError, white),
      'onSuccessContainer': (
        AppColors.onStatusSuccessContainer,
        AppColors.statusSuccessContainer,
      ),
      'onWarningContainer': (
        AppColors.onStatusWarningContainer,
        AppColors.statusWarningContainer,
      ),
      'onInfoContainer': (
        AppColors.onStatusInfoContainer,
        AppColors.statusInfoContainer,
      ),
      'onErrorContainer': (
        AppColors.onStatusErrorContainer,
        AppColors.statusErrorContainer,
      ),
      'onPrimaryRedSoft': (
        AppColors.onPrimaryRedSoft,
        AppColors.primaryRedSoft,
      ),
    };

    for (final entry in pairs.entries) {
      final (fg, bg) = entry.value;
      expect(
        _contrast(fg, bg),
        greaterThanOrEqualTo(4.5),
        reason: '${entry.key} contrast too low',
      );
    }
  });

  testWidgets('bundled fonts load without network access', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const Scaffold(body: Text('Presensi')),
      ),
    );

    await expectLater(GoogleFonts.pendingFonts(), completes);
  });
}
