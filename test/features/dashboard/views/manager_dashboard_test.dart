import 'package:e_presensimobile/app/theme/app_theme.dart';
import 'package:e_presensimobile/features/attendance/views/attendance_page.dart';
import 'package:e_presensimobile/features/dashboard/views/dashboard_manager.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/employee_layout.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/today_attendance_card.dart';
import 'package:e_presensimobile/features/dashboard/widgets/manager/manager_home_view.dart';
import 'package:e_presensimobile/features/dashboard/widgets/manager/team_approval_notice.dart';
import 'package:e_presensimobile/features/history/views/history_page.dart';
import 'package:e_presensimobile/features/notifications/views/notifications_page.dart';
import 'package:e_presensimobile/features/requests/views/submission_page.dart';
import 'package:e_presensimobile/shared/models/user_model.dart';
import 'package:e_presensimobile/shared/widgets/staggered_entrance_list.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

const _user = UserModel(
  id: 2,
  email: 'manager@example.com',
  name: 'Siti Rahmawati',
  role: 'manager',
  position: 'Manager Operasional',
  nopek: '765432',
);

/// Long but realistic values for the layout matrix.
const _longUser = UserModel(
  id: 2,
  email: 'muhammad.rizky.pratama@pertamina-patraniaga.com',
  name: 'Muhammad Rizky Pratama',
  role: 'manager',
  position: 'Manager Operasi Terminal BBM',
  nopek: '765432',
);

Future<void> _pumpHome(
  WidgetTester tester, {
  UserModel user = _user,
  DateTime? time,
}) {
  return tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: ManagerHomeView(
          user: user,
          now: () => time ?? DateTime(2026, 12, 6, 8, 42),
          onOpenAttendance: () {},
          onOpenRequests: () {},
          onOpenHistory: () {},
        ),
      ),
    ),
  );
}

Future<void> _pumpDashboard(WidgetTester tester, {UserModel user = _user}) {
  return tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.lightTheme,
      home: DashboardManager(user: user),
    ),
  );
}

int _selectedTab(WidgetTester tester) =>
    tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;

Future<void> _goHome(WidgetTester tester) async {
  await tester.tap(
    find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text('Beranda'),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  group('header', () {
    testWidgets('greeting, name, job details and NOPEK from /me', (
      tester,
    ) async {
      await _pumpHome(tester);
      await tester.pumpAndSettle();

      expect(find.text('Selamat pagi,'), findsOneWidget);
      expect(find.text('Siti Rahmawati'), findsWidgets);
      expect(find.text('Manager Operasional · NOPEK 765432'), findsOneWidget);
      expect(find.text('SR'), findsOneWidget); // initials avatar
      expect(find.byTooltip('Notifikasi'), findsOneWidget);
    });

    testWidgets('falls back to "Manager", never "Pekerja"', (tester) async {
      await _pumpHome(
        tester,
        user: const UserModel(
          id: 3,
          email: 'm@b.c',
          name: 'Budi',
          role: 'manager',
        ),
        time: DateTime(2026, 12, 6, 19),
      );
      await tester.pumpAndSettle();

      expect(find.text('Selamat malam,'), findsOneWidget);
      expect(find.text('Manager'), findsOneWidget);
      expect(find.text('Pekerja'), findsNothing);
    });

    testWidgets('only NOPEK, or only position, is shown alone', (tester) async {
      await _pumpHome(
        tester,
        user: const UserModel(
          id: 3,
          email: 'm@b.c',
          name: 'Budi',
          role: 'manager',
          nopek: '111',
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('NOPEK 111'), findsOneWidget);

      await _pumpHome(
        tester,
        user: const UserModel(
          id: 3,
          email: 'm@b.c',
          name: 'Budi',
          role: 'manager',
          position: 'Manager Area',
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Manager Area'), findsOneWidget);
    });

    testWidgets('empty name falls back to the email', (tester) async {
      await _pumpHome(
        tester,
        user: const UserModel(
          id: 3,
          email: 'manager@example.com',
          name: ' ',
          role: 'manager',
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('manager@example.com'), findsWidgets);
    });

    testWidgets('server photo is used; no bundled profile.jpg', (tester) async {
      await _pumpHome(
        tester,
        user: const UserModel(
          id: 2,
          email: 'manager@example.com',
          name: 'Siti Rahmawati',
          role: 'manager',
          profilePhoto: 'https://example.com/siti.jpg',
        ),
      );
      await tester.pump();

      final avatar = tester.widget<CircleAvatar>(find.byType(CircleAvatar));
      expect(avatar.foregroundImage, isA<NetworkImage>());
      expect(
        (avatar.foregroundImage! as NetworkImage).url,
        'https://example.com/siti.jpg',
      );
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName.contains('profile.jpg'),
        ),
        findsNothing,
      );
      expect(
        find.byWidgetPredicate(
          (w) => w is CircleAvatar && w.backgroundImage is AssetImage,
        ),
        findsNothing,
      );
      // Network images fail in tests; the initials stay underneath.
      await tester.pumpAndSettle();
      expect(find.text('SR'), findsOneWidget);
    });

    testWidgets('no photo: initials only', (tester) async {
      await _pumpHome(tester);
      await tester.pumpAndSettle();
      final avatar = tester.widget<CircleAvatar>(find.byType(CircleAvatar));
      expect(avatar.foregroundImage, isNull);
      expect(find.text('SR'), findsOneWidget);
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
                matching: find.text('Siti Rahmawati'),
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
  });

  group('content', () {
    testWidgets('sections in order: today, team approval, quick access', (
      tester,
    ) async {
      await _pumpHome(tester);
      await tester.pumpAndSettle();

      final today = tester.getTopLeft(find.text('Presensi hari ini')).dy;
      final team = tester.getTopLeft(find.text('Persetujuan tim')).dy;
      final quick = tester.getTopLeft(find.text('Akses Cepat')).dy;
      expect(today, lessThan(team));
      expect(team, lessThan(quick));
    });

    testWidgets('team approval is an honest notice, without controls', (
      tester,
    ) async {
      await _pumpHome(tester);
      await tester.pumpAndSettle();

      expect(find.text(TeamApprovalNotice.title), findsOneWidget);
      expect(
        '${TeamApprovalNotice.title}. ${TeamApprovalNotice.message}',
        'Persetujuan belum tersedia. Pengajuan cuti, izin, dan lembur tim '
            'akan tampil di sini setelah fitur persetujuan terhubung ke server.',
      );
      expect(find.text(TeamApprovalNotice.message), findsOneWidget);
      final notice = find.byType(TeamApprovalNotice);
      for (final type in [ButtonStyleButton, InkWell, IconButton, Icon]) {
        expect(
          find.descendant(of: notice, matching: find.byType(type)),
          findsNothing,
          reason: '$type',
        );
      }
    });

    testWidgets('no placeholders, fake numbers or dead controls', (
      tester,
    ) async {
      await _pumpHome(tester);
      await tester.pumpAndSettle();
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -2000));
      await tester.pumpAndSettle();

      for (final text in [
        'Ringkasan Karyawan',
        'Menunggu validasi',
        'Kunjungan dinas',
        'Karyawan cuti & izin',
        'Kehadiran Karyawan',
        'Approval Cuti',
        'Approval Izin',
        'Daftar Menunggu Persetujuan',
        'Tidak ada pengajuan menunggu',
        'Ringkasan Kehadiran',
        'Lihat Semua',
        '—',
        'MANAGER',
      ]) {
        expect(find.text(text), findsNothing, reason: text);
      }
      expect(
        find.byType(CustomPaint).evaluate().where((e) {
          final painter = (e.widget as CustomPaint).painter;
          return painter != null &&
              painter.runtimeType.toString().contains('Pie');
        }),
        isEmpty,
      );
    });

    testWidgets('quick access is exactly Absensi, Cuti, Izin, Riwayat', (
      tester,
    ) async {
      await _pumpHome(tester);
      await tester.pumpAndSettle();
      for (final label in ['Absensi', 'Cuti', 'Izin', 'Riwayat']) {
        expect(find.bySemanticsLabel(label), findsOneWidget, reason: label);
      }
    });

    testWidgets('red band stays still while the cards animate in', (
      tester,
    ) async {
      await _pumpHome(tester);
      await tester.pump(const Duration(milliseconds: 50)); // mid-animation

      final band = find.byKey(ManagerHomeView.headerBandKey);
      expect(band, findsOneWidget);
      expect(
        find.ancestor(of: band, matching: find.byType(StaggeredEntranceList)),
        findsNothing,
      );
      expect(
        find.ancestor(
          of: find.byType(TodayAttendanceCard),
          matching: find.byType(StaggeredEntranceList),
        ),
        findsOneWidget,
      );
      await tester.pumpAndSettle();
    });
  });

  group('navigation', () {
    testWidgets('Buka Presensi and every quick action open the right tab', (
      tester,
    ) async {
      await _pumpDashboard(tester);
      await tester.pumpAndSettle();
      expect(_selectedTab(tester), 0);

      await _tapVisible(tester, find.text('Buka Presensi'));
      expect(_selectedTab(tester), 1);
      expect(find.byType(AttendancePage), findsOneWidget);
      await _goHome(tester);

      final cases = <String, (int, Type)>{
        'Absensi': (1, AttendancePage),
        'Cuti': (2, SubmissionPage),
        'Izin': (2, SubmissionPage),
        'Riwayat': (3, HistoryPage),
      };
      for (final MapEntry(key: label, value: (tab, page)) in cases.entries) {
        final tile = find.descendant(
          of: find.byType(ManagerHomeView),
          matching: find.bySemanticsLabel(label),
        );
        await _tapVisible(tester, tile);
        expect(_selectedTab(tester), tab, reason: label);
        expect(find.byType(page), findsOneWidget, reason: label);
        await _goHome(tester);
      }
    });

    testWidgets('notification opens the notifications page', (tester) async {
      await _pumpDashboard(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Notifikasi'));
      await tester.pumpAndSettle();
      expect(find.byType(NotificationsPage), findsOneWidget);
    });

    testWidgets('system back returns to Beranda from another tab', (
      tester,
    ) async {
      await _pumpDashboard(tester);
      await tester.pumpAndSettle();
      await _tapVisible(tester, find.text('Buka Presensi'));
      expect(_selectedTab(tester), 1);

      final handled = await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(handled, isTrue);
      expect(_selectedTab(tester), 0);
      expect(find.text('Persetujuan tim'), findsOneWidget);
    });

    testWidgets('Pengajuan tab uses the same icon as pekerja', (tester) async {
      await _pumpDashboard(tester);
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.assignment_outlined), findsOneWidget);
      expect(find.byIcon(Icons.analytics_outlined), findsNothing);
    });
  });

  testWidgets('screen reader: combined nodes, headers, reading order', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _pumpHome(tester);
    await tester.pumpAndSettle();

    final notice = '${TeamApprovalNotice.title}. ${TeamApprovalNotice.message}';
    expect(find.bySemanticsLabel(notice), findsOneWidget);
    // Title and message are not read as separate items.
    expect(find.bySemanticsLabel(TeamApprovalNotice.title), findsNothing);
    expect(
      tester.getSemantics(find.text('Persetujuan tim')),
      isSemantics(isHeader: true),
    );
    // Hero is one node: greeting, name and job details together.
    expect(
      find.bySemanticsLabel(
        RegExp(
          r'Selamat pagi,.*Siti Rahmawati.*Manager Operasional',
          dotAll: true,
        ),
      ),
      findsOneWidget,
    );

    final order = [
      find.bySemanticsLabel(RegExp(r'^Selamat pagi,')),
      find.text('Presensi hari ini'),
      find.text('Persetujuan tim'),
      find.bySemanticsLabel(notice),
      find.text('Akses Cepat'),
      find.bySemanticsLabel('Absensi'),
    ];
    final ys = [for (final f in order) tester.getTopLeft(f.first).dy];
    expect(ys, orderedEquals([...ys]..sort()));
    semantics.dispose();
  });

  group('touch-target check', () {
    Future<void> pumpTarget(WidgetTester tester, Size size) {
      return tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox.fromSize(
                size: size,
                child: InkWell(onTap: () {}),
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('fails for a 40×40 target', (tester) async {
      await pumpTarget(tester, const Size(40, 40));
      expect(
        () => _expectTouchTargets(
          tester,
          'self-test',
          scope: find.byType(Scaffold),
        ),
        throwsA(isA<TestFailure>()),
      );
    });

    testWidgets('fails for a 120×47 target', (tester) async {
      await pumpTarget(tester, const Size(120, 47));
      expect(
        () => _expectTouchTargets(
          tester,
          'self-test',
          scope: find.byType(Scaffold),
        ),
        throwsA(isA<TestFailure>()),
      );
    });

    testWidgets('passes for a 48×48 target', (tester) async {
      await pumpTarget(tester, const Size(48, 48));
      _expectTouchTargets(tester, 'self-test', scope: find.byType(Scaffold));
    });

    testWidgets('finds the real targets on the manager home', (tester) async {
      await _pumpHome(tester);
      await tester.pumpAndSettle();
      final targets = find.descendant(
        of: find.byType(ManagerHomeView),
        matching: find.byWidgetPredicate(
          (w) =>
              (w is InkResponse && w.onTap != null) ||
              (w is ButtonStyleButton && w.onPressed != null) ||
              (w is IconButton && w.onPressed != null),
        ),
      );
      // Bell, Buka Presensi (+ its ink) and quick-action tiles on screen.
      expect(targets.evaluate().length, greaterThanOrEqualTo(3));
      expect(find.byTooltip('Notifikasi'), findsOneWidget);
      _expectTouchTargets(tester, 'home');
    });
  });

  group('layout', () {
    const devices = [
      _Device('iPhone SE', Size(375, 667), 20, 0),
      _Device('iPhone 15 Pro', Size(393, 852), 59, 34),
      _Device('iPhone 15 Pro Max', Size(430, 932), 59, 34),
      _Device('Android 320', Size(320, 568), 24, 48),
      _Device('Android 3-button', Size(360, 640), 24, 48),
      _Device('Android gesture', Size(412, 915), 32, 24),
      _Device('Tablet landscape', Size(1024, 768), 24, 0),
    ];

    for (final platform in const [TargetPlatform.android, TargetPlatform.iOS]) {
      for (final scale in const [1.0, 1.3, 2.0, 3.0]) {
        for (final device in devices) {
          testWidgets('${platform.name} ${device.name} @ ${scale}x', (
            tester,
          ) async {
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
            addTearDown(
              tester.platformDispatcher.clearTextScaleFactorTestValue,
            );
            final semantics = tester.ensureSemantics();

            await tester.pumpWidget(
              MaterialApp(
                theme: AppTheme.lightTheme.copyWith(platform: platform),
                home: const DashboardManager(user: _longUser),
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);

            // Header clears the status bar / Dynamic Island.
            expect(
              tester.getTopLeft(find.textContaining('Selamat')).dy,
              greaterThanOrEqualTo(device.top),
            );
            expect(
              tester.getTopLeft(find.byTooltip('Notifikasi')).dy,
              greaterThanOrEqualTo(device.top),
            );
            expect(
              tester.getBottomLeft(find.byType(NavigationBar)).dy,
              lessThanOrEqualTo(device.size.height),
            );

            // Width cap (checked for every card that is built).
            final cardWidths = <Type, double>{};
            void recordWidths() {
              for (final type in [TodayAttendanceCard, TeamApprovalNotice]) {
                final card = find.byType(type);
                if (card.evaluate().isEmpty) continue;
                cardWidths[type] = tester.getSize(card).width;
              }
            }

            recordWidths();
            _expectNoClippedText(tester, 'top');
            _expectTouchTargets(tester, 'top');

            var offset = 0.0;
            for (var i = 0; i < 30; i++) {
              await tester.drag(
                find.byType(CustomScrollView).first,
                const Offset(0, -250),
              );
              await tester.pumpAndSettle();
              expect(tester.takeException(), isNull);
              _expectNoClippedText(tester, 'scroll $i');
              _expectTouchTargets(tester, 'scroll $i');
              recordWidths();
              final now = tester
                  .state<ScrollableState>(find.byType(Scrollable).first)
                  .position
                  .pixels;
              if (now == offset) break;
              offset = now;
            }

            expect(cardWidths.keys, hasLength(2));
            for (final width in cardWidths.values) {
              expect(width, lessThanOrEqualTo(EmployeeLayout.maxContentWidth));
            }

            // Last section is reachable above the navigation bar.
            final lastTile = find.descendant(
              of: find.byType(ManagerHomeView),
              matching: find.bySemanticsLabel('Riwayat'),
            );
            expect(
              tester.getBottomLeft(lastTile).dy,
              lessThanOrEqualTo(
                tester.getTopLeft(find.byType(NavigationBar)).dy,
              ),
            );
            semantics.dispose();
          });
        }
      }
    }
  });
}

/// No paragraph is shorter than its own text (clipped) or ellipsized.
///
/// The app bar is skipped: its compact title is a one-line repeat of the
/// name, which is shown in full in the hero right below it.
void _expectNoClippedText(WidgetTester tester, String reason) {
  final appBarTexts = find
      .descendant(of: find.byType(AppBar), matching: find.byType(RichText))
      .evaluate()
      .toSet();
  for (final element
      in find
          .descendant(
            of: find.byType(ManagerHomeView),
            matching: find.byType(RichText),
          )
          .evaluate()) {
    if (appBarTexts.contains(element)) continue;
    final paragraph = element.renderObject! as RenderParagraph;
    if (!paragraph.hasSize || !paragraph.attached) continue;
    final textHeight = paragraph.getMaxIntrinsicHeight(paragraph.size.width);
    expect(
      paragraph.size.height,
      greaterThanOrEqualTo(textHeight - 0.5),
      reason: '$reason: clipped "${paragraph.text.toPlainText()}"',
    );
    expect(
      paragraph.didExceedMaxLines,
      isFalse,
      reason: '$reason: truncated "${paragraph.text.toPlainText()}"',
    );
  }
}

/// Every enabled tap target inside [scope] (by default the manager home,
/// including its app bar) is at least 48×48 as laid out.
///
/// Measures the rendered box of each enabled `InkResponse` (InkWell),
/// `ButtonStyleButton` and `IconButton`, so it reflects the real hit area.
/// Semantics rects are not used: they are clipped by the viewport while a
/// target is partly scrolled under the pinned app bar.
void _expectTouchTargets(WidgetTester tester, String reason, {Finder? scope}) {
  final targets = find.descendant(
    of: scope ?? find.byType(ManagerHomeView),
    matching: find.byWidgetPredicate(
      (w) =>
          (w is InkResponse && w.onTap != null) ||
          (w is ButtonStyleButton && w.onPressed != null) ||
          (w is IconButton && w.onPressed != null),
    ),
  );
  final elements = targets.evaluate().toList();
  expect(elements, isNotEmpty, reason: '$reason: no tap targets found');
  for (final element in elements) {
    final box = element.renderObject;
    if (box is! RenderBox || !box.hasSize || !box.attached) continue;
    final widget = element.widget;
    final name = switch (widget) {
      IconButton(:final tooltip) => 'IconButton "$tooltip"',
      _ => widget.runtimeType.toString(),
    };
    expect(
      box.size.width,
      greaterThanOrEqualTo(48),
      reason: '$reason: $name width ${box.size}',
    );
    expect(
      box.size.height,
      greaterThanOrEqualTo(48),
      reason: '$reason: $name height ${box.size}',
    );
  }
}

class _Device {
  const _Device(this.name, this.size, this.top, this.bottom);
  final String name;
  final Size size;
  final double top;
  final double bottom;
}
