import 'package:flutter/rendering.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/employee_dashboard_header.dart';
import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:e_presensimobile/app/theme/app_theme.dart';
import 'package:e_presensimobile/features/attendance/views/attendance_page.dart';
import 'package:e_presensimobile/features/dashboard/views/dashboard_pekerja.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/employee_home_view.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/today_attendance_card.dart';
import 'package:e_presensimobile/shared/models/user_model.dart';
import 'package:e_presensimobile/shared/widgets/staggered_entrance_list.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

const _user = UserModel(
  id: 1,
  email: 'pekerja@example.com',
  name: 'Muhammad Rafiqi Pratama',
  role: 'pekerja',
  position: 'Operator Lapangan',
  nopek: '123456',
);

class _Device {
  const _Device(this.name, this.platform, this.size, this.top, this.bottom);
  final String name;
  final TargetPlatform platform;
  final Size size;
  final double top;
  final double bottom;
}

const _devices = [
  _Device('iPhone SE', TargetPlatform.iOS, Size(375, 667), 20, 0),
  _Device('iPhone 15 Pro', TargetPlatform.iOS, Size(393, 852), 59, 34),
  _Device('iPhone 15 Pro Max', TargetPlatform.iOS, Size(430, 932), 59, 34),
  _Device('Android 320', TargetPlatform.android, Size(320, 568), 24, 48),
  _Device('Android 3-button', TargetPlatform.android, Size(360, 640), 24, 48),
  _Device('Android gesture', TargetPlatform.android, Size(412, 915), 32, 24),
  _Device('Tablet landscape', TargetPlatform.android, Size(1024, 768), 24, 0),
];

Future<void> _pumpHome(
  WidgetTester tester, {
  DateTime? time,
  UserModel user = _user,
  List<String>? taps,
}) {
  return tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: EmployeeHomeView(
          user: user,
          now: () => time ?? DateTime(2026, 12, 6, 8, 42),
          onOpenAttendance: () => taps?.add('attendance'),
          onOpenRequests: () => taps?.add('requests'),
          onOpenHistory: () => taps?.add('history'),
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('header shows greeting, name and job details from /me', (
    tester,
  ) async {
    await _pumpHome(tester);
    await tester.pumpAndSettle();

    expect(find.text('Selamat pagi,'), findsOneWidget);
    expect(find.text('Muhammad Rafiqi Pratama'), findsWidgets);
    expect(find.text('Operator Lapangan · NOPEK 123456'), findsOneWidget);
    expect(find.text('MR'), findsOneWidget); // initials avatar
    expect(find.byTooltip('Notifikasi'), findsOneWidget);
  });

  testWidgets('red band stays still while the cards animate in', (
    tester,
  ) async {
    await _pumpHome(tester);
    await tester.pump(const Duration(milliseconds: 50)); // mid-animation

    final band = find.byKey(EmployeeHomeView.headerBandKey);
    expect(band, findsOneWidget);
    // Not faded or slid with the cards, so no white gap under the header.
    expect(
      find.ancestor(of: band, matching: find.byType(StaggeredEntranceList)),
      findsNothing,
    );
    final bandTop = tester.getTopLeft(band).dy;
    final heroBottom = tester
        .getBottomLeft(find.text('Operator Lapangan · NOPEK 123456'))
        .dy;
    expect(bandTop, greaterThan(heroBottom));

    // The today card itself is still animating in.
    expect(
      find.ancestor(
        of: find.byType(TodayAttendanceCard),
        matching: find.byType(StaggeredEntranceList),
      ),
      findsWidgets,
    );
    await tester.pumpAndSettle();
  });

  testWidgets('falls back to role label when position and NOPEK are absent', (
    tester,
  ) async {
    await _pumpHome(
      tester,
      user: const UserModel(
        id: 2,
        email: 'a@b.c',
        name: 'Budi',
        role: 'pekerja',
      ),
      time: DateTime(2026, 12, 6, 19),
    );
    await tester.pumpAndSettle();

    expect(find.text('Selamat malam,'), findsOneWidget);
    expect(find.text('Pekerja'), findsOneWidget);
  });

  testWidgets('today card shows date and clock but no invented status', (
    tester,
  ) async {
    final taps = <String>[];
    await _pumpHome(tester, taps: taps);
    await tester.pumpAndSettle();

    expect(find.text('Presensi hari ini'), findsOneWidget);
    expect(find.text('Minggu, 6 Desember 2026'), findsOneWidget);
    expect(find.text('08:42'), findsOneWidget);
    expect(find.text('Status presensi belum tersedia'), findsOneWidget);
    expect(find.text('--:--'), findsNWidgets(2));

    // Exactly one primary (filled) action on the screen.
    expect(find.byType(FilledButton), findsOneWidget);
    await tester.tap(find.text('Buka Presensi'));
    expect(taps, ['attendance']);
  });

  testWidgets('summary shows placeholders, not numbers', (tester) async {
    await _pumpHome(tester);
    await tester.pumpAndSettle();

    expect(find.text('Ringkasan Kehadiran'), findsOneWidget);
    expect(find.text('Data ringkasan belum tersedia.'), findsOneWidget);
    expect(find.text('—'), findsNWidgets(3));
    expect(find.text('Lembur'), findsOneWidget);
    expect(find.text('Kosong Sementara'), findsOneWidget);
    expect(find.text('Rasio kehadiran'), findsOneWidget);
    expect(find.text('Sisa cuti tahunan'), findsOneWidget);
    expect(find.text('Absensi terakhir'), findsOneWidget);
    expect(find.textContaining('API'), findsNothing);
  });

  testWidgets('compact name appears in the app bar after scrolling', (
    tester,
  ) async {
    await _pumpHome(tester);
    await tester.pumpAndSettle();

    double compactOpacity() => tester
        .widget<AnimatedOpacity>(
          find.ancestor(
            of: find.descendant(
              of: find.byType(AppBar),
              matching: find.text('Muhammad Rafiqi Pratama'),
            ),
            matching: find.byType(AnimatedOpacity),
          ),
        )
        .opacity;

    expect(compactOpacity(), 0);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(compactOpacity(), 1);
  });

  testWidgets('Buka Presensi and quick actions switch dashboard tabs', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const DashboardPekerja(user: _user),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Buka Presensi'));
    await tester.pumpAndSettle();
    expect(find.byType(AttendancePage), findsOneWidget);
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      1,
    );
  });

  testWidgets('Buka Presensi keeps its 52 dp height at 1.0x', (tester) async {
    await _pumpHome(tester);
    await tester.pumpAndSettle();
    final button = find.ancestor(
      of: find.text('Buka Presensi'),
      matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
    );
    expect(tester.getSize(button).height, AppSizes.buttonHeightLarge);
  });

  for (final scale in const [2.0, 3.0]) {
    for (final size in const [
      Size(320, 568),
      Size(393, 852),
      Size(1024, 768),
    ]) {
      testWidgets('long name and Buka Presensi are not cut: '
          '${size.width.toInt()}w @ ${scale}x', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        await _pumpHome(
          tester,
          user: const UserModel(
            id: 1,
            email: 'pekerja@example.com',
            name: 'Muhammad Rizky Pratama Wijayakusuma',
            role: 'pekerja',
            position: 'Operator Lapangan Terminal BBM',
            nopek: '123456',
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        for (final finder in [
          find.byType(EmployeeProfileHero),
          find.byType(TodayAttendanceCard),
        ]) {
          await tester.dragUntilVisible(
            finder,
            find.byType(CustomScrollView),
            const Offset(0, -150),
          );
          await tester.pumpAndSettle();
          for (final element
              in find
                  .descendant(of: finder, matching: find.byType(RichText))
                  .evaluate()) {
            final paragraph = element.renderObject! as RenderParagraph;
            final text = paragraph.text.toPlainText();
            expect(
              paragraph.size.height,
              greaterThanOrEqualTo(
                paragraph.getMaxIntrinsicHeight(paragraph.size.width) - 0.5,
              ),
              reason: 'clipped "$text"',
            );
            expect(
              paragraph.didExceedMaxLines,
              isFalse,
              reason: 'truncated "$text"',
            );
          }
        }
      });
    }
  }

  for (final scale in const [1.0, 1.3, 2.0]) {
    for (final device in _devices) {
      testWidgets('no overflow and safe areas respected: ${device.name} '
          '@ ${scale}x', (tester) async {
        tester.view.physicalSize = device.size;
        tester.view.devicePixelRatio = 1;
        tester.view.padding = FakeViewPadding(
          top: device.top,
          bottom: device.bottom,
        );
        tester.view.viewPadding = FakeViewPadding(
          top: device.top,
          bottom: device.bottom,
        );
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme.copyWith(platform: device.platform),
            home: const DashboardPekerja(user: _user),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // Header content clears the status bar / Dynamic Island.
        final greetingTop = tester
            .getTopLeft(find.textContaining('Selamat'))
            .dy;
        expect(greetingTop, greaterThanOrEqualTo(device.top));
        final bellTop = tester.getTopLeft(find.byTooltip('Notifikasi')).dy;
        expect(bellTop, greaterThanOrEqualTo(device.top));

        // Navigation bar stays on screen above the home indicator.
        final navBottom = tester.getBottomLeft(find.byType(NavigationBar)).dy;
        expect(navBottom, lessThanOrEqualTo(device.size.height));

        // Content width is capped on wide screens.
        expect(
          tester.getSize(find.byType(TodayAttendanceCard)).width,
          lessThanOrEqualTo(EmployeeHomeView.maxContentWidth),
        );

        // Scroll to the end: last section is reachable and nothing overflows.
        await tester.drag(
          find.byType(CustomScrollView).first,
          const Offset(0, -4000),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final emptyBottom = tester
            .getBottomLeft(find.text('Riwayat presensi akan muncul di sini.'))
            .dy;
        final navTop = tester.getTopLeft(find.byType(NavigationBar)).dy;
        expect(emptyBottom, lessThanOrEqualTo(navTop));
      });
    }
  }
}
