import 'package:e_presensimobile/app/theme/app_theme.dart';
import 'package:e_presensimobile/features/approval/views/approval_page.dart';
import 'package:e_presensimobile/features/attendance/views/attendance_page.dart';
import 'package:e_presensimobile/features/dashboard/views/dashboard_pengawas.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/employee_layout.dart';
import 'package:e_presensimobile/features/dashboard/widgets/employee/today_attendance_card.dart';
import 'package:e_presensimobile/features/dashboard/widgets/pengawas/pengawas_home_view.dart';
import 'package:e_presensimobile/features/dashboard/widgets/pengawas/pengawas_quick_access.dart';
import 'package:e_presensimobile/features/dashboard/widgets/pengawas/pengawas_validation_notice.dart';
import 'package:e_presensimobile/features/history/views/history_page.dart';
import 'package:e_presensimobile/features/notifications/views/notifications_page.dart';
import 'package:e_presensimobile/features/profile/presentation/screen/profile_page.dart';
import 'package:e_presensimobile/features/requests/views/submission_page.dart';
import 'package:e_presensimobile/shared/models/user_model.dart';
import 'package:e_presensimobile/shared/widgets/staggered_entrance_list.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

const _user = UserModel(
  id: 3,
  email: 'pengawas@example.com',
  name: 'Andi Wijaya',
  role: 'pengawas',
  position: 'Pengawas Lapangan',
  nopek: '345678',
);

/// Long but realistic values for the layout matrix.
const _longUser = UserModel(
  id: 3,
  email: 'muhammad.rizky.pratama@pertamina-patraniaga.com',
  name: 'Muhammad Rizky Pratama Wijayakusuma',
  role: 'pengawas',
  position: 'Pengawas Operasi Terminal BBM',
  nopek: '345678',
);

const _validationPageText =
    'Fitur validasi tim belum tersedia. Informasi pengajuan dan proses '
    'validasi akan ditampilkan setelah alur kerja serta kewenangan Pengawas '
    'ditetapkan dan terhubung ke server.';

Future<void> _pumpHome(
  WidgetTester tester, {
  UserModel user = _user,
  DateTime? time,
}) {
  return tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: PengawasHomeView(
          user: user,
          now: () => time ?? DateTime(2026, 12, 6, 8, 42),
          onOpenAttendance: () {},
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
      home: DashboardPengawas(user: user),
    ),
  );
}

int _selectedTab(WidgetTester tester) =>
    tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;

Finder _navItem(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

Future<void> _goHome(WidgetTester tester) async {
  await tester.tap(_navItem('Beranda'));
  await tester.pumpAndSettle();
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder _homeTile(String label) => find.descendant(
  of: find.byType(PengawasHomeView),
  matching: find.bySemanticsLabel(label),
);

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  group('header', () {
    testWidgets('greeting, name, job details and NOPEK from /me', (
      tester,
    ) async {
      await _pumpHome(tester);
      await tester.pumpAndSettle();

      expect(find.text('Selamat pagi,'), findsOneWidget);
      expect(find.text('Andi Wijaya'), findsWidgets);
      expect(find.text('Pengawas Lapangan · NOPEK 345678'), findsOneWidget);
      expect(find.text('AW'), findsOneWidget);
      expect(find.byTooltip('Notifikasi'), findsOneWidget);
    });

    testWidgets('falls back to "Pengawas", never "Pekerja" or uppercase', (
      tester,
    ) async {
      await _pumpHome(
        tester,
        user: const UserModel(
          id: 4,
          email: 'p@b.c',
          name: 'Budi',
          role: 'pengawas',
        ),
        time: DateTime(2026, 12, 6, 19),
      );
      await tester.pumpAndSettle();

      expect(find.text('Selamat malam,'), findsOneWidget);
      expect(find.text('Pengawas'), findsOneWidget);
      expect(find.text('Pekerja'), findsNothing);
      expect(find.text('PENGAWAS'), findsNothing);
    });

    testWidgets('empty name falls back to the email', (tester) async {
      await _pumpHome(
        tester,
        user: const UserModel(
          id: 4,
          email: 'pengawas@example.com',
          name: ' ',
          role: 'pengawas',
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('pengawas@example.com'), findsWidgets);
    });

    testWidgets('server photo is used; no bundled profile.jpg', (tester) async {
      await _pumpHome(
        tester,
        user: const UserModel(
          id: 3,
          email: 'pengawas@example.com',
          name: 'Andi Wijaya',
          role: 'pengawas',
          profilePhoto: 'https://example.com/andi.jpg',
        ),
      );
      await tester.pump();

      final avatar = tester.widget<CircleAvatar>(find.byType(CircleAvatar));
      expect(
        (avatar.foregroundImage! as NetworkImage).url,
        'https://example.com/andi.jpg',
      );
      expect(
        find.byWidgetPredicate(
          (w) => w is CircleAvatar && w.backgroundImage is AssetImage,
        ),
        findsNothing,
      );
      await tester.pumpAndSettle();
      expect(find.text('AW'), findsOneWidget); // initials under a failed load
    });
  });

  group('content', () {
    testWidgets('sections in order: today, validation, quick access', (
      tester,
    ) async {
      await _pumpHome(tester);
      await tester.pumpAndSettle();

      final today = tester.getTopLeft(find.text('Presensi hari ini')).dy;
      final team = tester.getTopLeft(find.text('Validasi tim')).dy;
      final quick = tester.getTopLeft(find.text('Akses Cepat')).dy;
      expect(today, lessThan(team));
      expect(team, lessThan(quick));
    });

    testWidgets('validation notice: neutral text, no controls or counts', (
      tester,
    ) async {
      await _pumpHome(tester);
      await tester.pumpAndSettle();

      expect(find.text('Validasi belum tersedia'), findsOneWidget);
      expect(
        find.text(
          'Informasi validasi tim akan tampil di sini setelah alur kerja dan '
          'kewenangan Pengawas ditetapkan serta terhubung ke server.',
        ),
        findsOneWidget,
      );
      final notice = find.byType(PengawasValidationNotice);
      for (final type in [ButtonStyleButton, InkWell, IconButton, Icon]) {
        expect(
          find.descendant(of: notice, matching: find.byType(type)),
          findsNothing,
          reason: '$type',
        );
      }
    });

    testWidgets('quick access is exactly Absensi and Riwayat', (tester) async {
      await _pumpHome(tester);
      await tester.pumpAndSettle();

      final quick = find.byType(PengawasQuickAccess);
      for (final label in ['Absensi', 'Riwayat']) {
        expect(
          find.descendant(of: quick, matching: find.text(label)),
          findsOneWidget,
          reason: label,
        );
      }
      for (final label in ['Cuti', 'Izin', 'Lembur', 'Dinas']) {
        expect(find.text(label), findsNothing, reason: label);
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
        'Pengajuan Terbaru',
        'Belum ada pengajuan',
        'Lihat Semua',
        'Ini halaman Approval',
        '—',
        'Selamat Datang,',
      ]) {
        expect(find.text(text), findsNothing, reason: text);
      }
    });

    testWidgets('red band stays still while the cards animate in', (
      tester,
    ) async {
      await _pumpHome(tester);
      await tester.pump(const Duration(milliseconds: 50));

      final band = find.byKey(PengawasHomeView.headerBandKey);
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

  group('Validasi tab', () {
    testWidgets('shows the agreed message only, no list or actions', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(body: ApprovalPage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Validasi'), findsOneWidget); // page title
      expect(
        '${ApprovalPage.title} ${ApprovalPage.message}',
        _validationPageText,
      );
      expect(find.text(ApprovalPage.title), findsOneWidget);
      expect(find.text(ApprovalPage.message), findsOneWidget);
      // Only the notification button is interactive.
      final page = find.byType(ApprovalPage);
      expect(
        find.descendant(of: page, matching: find.byType(ButtonStyleButton)),
        findsNothing,
      );
      expect(
        find.descendant(of: page, matching: find.byType(IconButton)),
        findsOneWidget,
      );
      expect(find.byTooltip('Notifikasi'), findsOneWidget);
    });

    testWidgets('message is one screen-reader node', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(body: ApprovalPage()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel(_validationPageText), findsOneWidget);
      expect(find.bySemanticsLabel(ApprovalPage.title), findsNothing);
      semantics.dispose();
    });
  });

  group('navigation', () {
    testWidgets('tabs: Beranda, Presensi, Validasi, Riwayat, Profil', (
      tester,
    ) async {
      await _pumpDashboard(tester);
      await tester.pumpAndSettle();

      for (final label in [
        'Beranda',
        'Presensi',
        'Validasi',
        'Riwayat',
        'Profil',
      ]) {
        expect(_navItem(label), findsOneWidget, reason: label);
      }
      expect(_navItem('Approval'), findsNothing);
      expect(_navItem('Pengajuan'), findsNothing);

      final cases = <String, (int, Type)>{
        'Presensi': (1, AttendancePage),
        'Validasi': (2, ApprovalPage),
        'Riwayat': (3, HistoryPage),
        'Profil': (4, ProfilePage),
      };
      for (final MapEntry(key: label, value: (tab, page)) in cases.entries) {
        await tester.tap(_navItem(label));
        await tester.pumpAndSettle();
        expect(_selectedTab(tester), tab, reason: label);
        expect(find.byType(page), findsOneWidget, reason: label);
        await _goHome(tester);
      }
      // No request form for pengawas.
      expect(find.byType(SubmissionPage), findsNothing);
    });

    testWidgets('Buka Presensi, Absensi and Riwayat open the right tab', (
      tester,
    ) async {
      await _pumpDashboard(tester);
      await tester.pumpAndSettle();

      await _tapVisible(tester, find.text('Buka Presensi'));
      expect(_selectedTab(tester), 1);
      expect(find.byType(AttendancePage), findsOneWidget);
      await _goHome(tester);

      await _tapVisible(tester, _homeTile('Absensi'));
      expect(_selectedTab(tester), 1);
      await _goHome(tester);

      await _tapVisible(tester, _homeTile('Riwayat'));
      expect(_selectedTab(tester), 3);
      expect(find.byType(HistoryPage), findsOneWidget);
    });

    testWidgets('notification opens the notifications page', (tester) async {
      await _pumpDashboard(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Notifikasi'));
      await tester.pumpAndSettle();
      expect(find.byType(NotificationsPage), findsOneWidget);
    });

    testWidgets('back from another tab returns to Beranda; from Beranda the '
        'route may pop', (tester) async {
      await _pumpDashboard(tester);
      await tester.pumpAndSettle();

      PopScope popScope() =>
          tester
                  .widgetList(
                    find.ancestor(
                      of: find.byType(NavigationBar),
                      matching: find.byWidgetPredicate((w) => w is PopScope),
                    ),
                  )
                  .first
              as PopScope;
      expect(popScope().canPop, isTrue);

      for (final label in ['Validasi', 'Riwayat', 'Profil', 'Presensi']) {
        await tester.tap(_navItem(label));
        await tester.pumpAndSettle();
        expect(popScope().canPop, isFalse, reason: label);
        final handled = await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(handled, isTrue, reason: label);
        expect(_selectedTab(tester), 0, reason: label);
        expect(find.text('Validasi tim'), findsOneWidget, reason: label);
      }
      expect(popScope().canPop, isTrue);
    });
  });

  testWidgets('screen reader: combined nodes, headers, reading order', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _pumpHome(tester);
    await tester.pumpAndSettle();

    const notice =
        '${PengawasValidationNotice.title}. ${PengawasValidationNotice.message}';
    expect(find.bySemanticsLabel(notice), findsOneWidget);
    expect(find.bySemanticsLabel(PengawasValidationNotice.title), findsNothing);
    for (final header in ['Validasi tim', 'Akses Cepat']) {
      expect(
        tester.getSemantics(find.text(header)),
        isSemantics(isHeader: true),
        reason: header,
      );
    }
    expect(
      find.bySemanticsLabel(
        RegExp(
          r'Selamat pagi,.*Andi Wijaya.*Pengawas Lapangan · NOPEK 345678',
          dotAll: true,
        ),
      ),
      findsOneWidget,
    );
    final order = [
      find.bySemanticsLabel(RegExp(r'^Selamat pagi,')),
      find.text('Presensi hari ini'),
      find.text('Validasi tim'),
      find.bySemanticsLabel(notice),
      find.text('Akses Cepat'),
      _homeTile('Absensi'),
      _homeTile('Riwayat'),
    ];
    final ys = [for (final f in order) tester.getTopLeft(f.first).dy];
    expect(ys, orderedEquals([...ys]..sort()));
    await tester.ensureVisible(_homeTile('Absensi'));
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(_homeTile('Absensi')),
      isSemantics(label: 'Absensi', isButton: true, hasTapAction: true),
    );

    semantics.dispose();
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

            await tester.pumpWidget(
              MaterialApp(
                theme: AppTheme.lightTheme.copyWith(platform: platform),
                home: const DashboardPengawas(user: _longUser),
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

            final home = find.byType(PengawasHomeView);
            final cardWidths = <Type, double>{};
            void checkStep(String reason) {
              expect(tester.takeException(), isNull, reason: reason);
              _expectNoClippedText(tester, home, reason);
              _expectTouchTargets(tester, home, reason);
              for (final type in [
                TodayAttendanceCard,
                PengawasValidationNotice,
                PengawasQuickAccess,
              ]) {
                final card = find.byType(type);
                if (card.evaluate().isEmpty) continue;
                cardWidths[type] = tester.getSize(card).width;
              }
            }

            checkStep('top');
            var offset = 0.0;
            for (var i = 0; i < 30; i++) {
              await tester.drag(
                find.byType(CustomScrollView).first,
                const Offset(0, -250),
              );
              await tester.pumpAndSettle();
              checkStep('scroll $i');
              final now = tester
                  .state<ScrollableState>(find.byType(Scrollable).first)
                  .position
                  .pixels;
              if (now == offset) break;
              offset = now;
            }

            expect(cardWidths.keys, hasLength(3));
            for (final width in cardWidths.values) {
              expect(width, lessThanOrEqualTo(EmployeeLayout.maxContentWidth));
            }

            // Last tile is reachable above the navigation bar.
            expect(
              tester.getBottomLeft(_homeTile('Riwayat')).dy,
              lessThanOrEqualTo(
                tester.getTopLeft(find.byType(NavigationBar)).dy,
              ),
            );

            // Validasi tab fits too.
            await tester.tap(_navItem('Validasi'));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull, reason: 'Validasi');
            final page = find.byType(ApprovalPage);
            _expectNoClippedText(tester, page, 'Validasi');
            _expectTouchTargets(tester, page, 'Validasi');
            expect(
              tester.getSize(find.byType(Card).last).width,
              lessThanOrEqualTo(EmployeeLayout.maxContentWidth),
            );
            await tester.drag(page, const Offset(0, -2000));
            await tester.pumpAndSettle();
            expect(
              tester.getBottomLeft(find.text(ApprovalPage.message)).dy,
              lessThanOrEqualTo(
                tester.getTopLeft(find.byType(NavigationBar)).dy,
              ),
            );
          });
        }
      }
    }
  });
}

/// No paragraph in [scope] is shorter than its text (clipped) or
/// ellipsized. The app bar's one-line compact title is skipped: the full
/// name is shown in the hero right below it.
void _expectNoClippedText(WidgetTester tester, Finder scope, String reason) {
  final appBarTexts = find
      .descendant(of: find.byType(AppBar), matching: find.byType(RichText))
      .evaluate()
      .toSet();
  for (final element
      in find
          .descendant(of: scope, matching: find.byType(RichText))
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

/// Every enabled tap target in [scope] is at least 48×48 as laid out
/// (rendered box of InkWell / ButtonStyleButton / IconButton).
void _expectTouchTargets(WidgetTester tester, Finder scope, String reason) {
  final targets = find.descendant(
    of: scope,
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
    expect(
      box.size.width,
      greaterThanOrEqualTo(48),
      reason: '$reason: ${element.widget.runtimeType} width ${box.size}',
    );
    expect(
      box.size.height,
      greaterThanOrEqualTo(48),
      reason: '$reason: ${element.widget.runtimeType} height ${box.size}',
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
