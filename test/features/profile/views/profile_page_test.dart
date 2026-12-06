import 'dart:async';

import 'package:e_presensimobile/app/theme/app_colors.dart';
import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:e_presensimobile/app/theme/app_theme.dart';
import 'package:e_presensimobile/features/profile/presentation/screen/profile_page.dart';
import 'package:e_presensimobile/features/profile/widgets/profile_avatar.dart';
import 'package:e_presensimobile/features/profile/widgets/profile_info_section.dart';
import 'package:e_presensimobile/shared/models/user_model.dart';
import 'package:e_presensimobile/shared/widgets/app_page_header.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

const _user = UserModel(
  id: 1,
  name: 'Budi Santoso',
  email: 'budi@example.com',
  role: 'pekerja',
  profilePhoto: 'https://example.com/profile.jpg',
  phoneNumber: '08123456789',
  nopek: '123456',
  position: 'Staff',
);

const _minimalUser = UserModel(
  id: 2,
  name: 'Sari',
  email: 'sari@example.com',
  role: 'manager',
);

const _longUser = UserModel(
  id: 3,
  name: 'Muhammad Rizky Pratama Wijaya Kusumanegara',
  email: 'muhammad.rizky.pratama.wijaya@pertamina-refinery-unit.example.com',
  role: 'pengawas',
  nopek: '1928374655',
  position: 'Senior Supervisor Operasi Produksi Kilang Unit Pengolahan',
);

Future<void> _pump(
  WidgetTester tester, {
  UserModel user = _user,
  FutureOr<void> Function()? onLogout,
  TargetPlatform platform = TargetPlatform.android,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.lightTheme.copyWith(platform: platform),
      home: Scaffold(
        body: ProfilePage(user: user, onLogout: onLogout ?? () {}),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder get _logoutButton => find.byKey(const ValueKey('profile-logout-button'));

bool _logoutEnabled(WidgetTester tester) =>
    tester.widget<FilledButton>(_logoutButton).onPressed != null;

Future<void> _tapLogout(WidgetTester tester) async {
  await tester.ensureVisible(_logoutButton);
  await tester.pumpAndSettle();
  await tester.tap(_logoutButton);
  await tester.pumpAndSettle();
}

/// Confirm button inside the native dialog (Material or Cupertino).
Finder get _confirmKeluar => find.descendant(
  of: find.byWidgetPredicate(
    (w) => w is AlertDialog || w is CupertinoAlertDialog,
  ),
  matching: find.text('Keluar'),
);

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('header: "Profil", red, centered, notification button', (
    tester,
  ) async {
    await _pump(tester);

    final header = tester.widget<AppPageHeader>(
      find.byKey(const ValueKey('profile-header')),
    );
    expect(header.title, 'Profil');
    expect(header.centerTitle, isTrue);
    final appBar = tester.widget<SliverAppBar>(find.byType(SliverAppBar));
    expect(appBar.backgroundColor, AppColors.primaryRed);
    expect(appBar.primary, isTrue);
    expect(appBar.systemOverlayStyle?.statusBarColor, AppColors.primaryRed);
    expect(find.byIcon(Icons.arrow_back), findsNothing);
  });

  testWidgets('notification button opens Notifikasi', (tester) async {
    await _pump(tester);
    await tester.tap(find.byTooltip('Notifikasi'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada notifikasi'), findsOneWidget);
  });

  testWidgets('shows account data; role once; no unavailable menus', (
    tester,
  ) async {
    await _pump(tester);

    for (final text in [
      'Budi Santoso',
      'Informasi akun',
      'Email',
      'budi@example.com',
      'Nomor HP',
      '08123456789',
      'NOPEK',
      '123456',
      'Jabatan',
      'Staff',
      'Keluar',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(find.text('Pekerja'), findsOneWidget);
    expect(find.text('Peran Akun'), findsNothing);
    expect(find.text(ProfileInfoSection.unavailable), findsNothing);

    for (final removed in [
      'Ubah Password',
      'Riwayat Login',
      'Pusat Bantuan',
      'Tentang Aplikasi',
      'Kebijakan Privasi',
      'AKUN & APLIKASI',
    ]) {
      expect(find.text(removed), findsNothing, reason: removed);
    }
    expect(find.byTooltip('Ubah foto profil'), findsNothing);
    expect(find.textContaining('belum tersedia di aplikasi'), findsNothing);
    expect(
      find.byKey(const ValueKey('profile-identity-backdrop')),
      findsNothing,
    );
    expect(find.byType(ListTile), findsNothing);
    // No icons on the info rows.
    expect(
      find.descendant(of: find.byType(Card), matching: find.byType(Icon)),
      findsNothing,
    );
  });

  testWidgets('Keluar matches the other primary buttons', (tester) async {
    await _pump(tester);
    final button = tester.widget<FilledButton>(_logoutButton);
    // Theme style, no per-button overrides (same as "Kirim pengajuan").
    expect(button.style, isNull);
    expect(
      find.descendant(of: _logoutButton, matching: find.byType(Icon)),
      findsNothing,
    );
    final size = tester.getSize(_logoutButton);
    expect(size.height, greaterThanOrEqualTo(AppSizes.buttonHeightLarge));
    final card = tester.getSize(find.byType(Card).first);
    expect(size.width, card.width);
  });

  testWidgets('info rows are start-aligned and span the card', (tester) async {
    await _pump(tester, user: _minimalUser);
    final card = tester.getRect(find.byType(Card).last);
    for (final text in ['Email', 'sari@example.com', 'Nomor HP', 'NOPEK']) {
      expect(
        tester.getTopLeft(find.text(text)).dx,
        moreOrLessEquals(card.left + 16, epsilon: 1),
        reason: text,
      );
    }
    final identity = tester.getRect(find.byType(Card).first);
    expect(
      tester.getTopLeft(find.text('Sari')).dx,
      greaterThan(identity.left + 16 + 64),
      reason: 'name sits after the avatar',
    );
  });

  testWidgets('empty optional fields: muted "Belum tersedia"', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester, user: _minimalUser);

    expect(find.text('Belum tersedia'), findsNWidgets(3));
    final style = tester.widget<Text>(find.text('Belum tersedia').first).style;
    expect(style?.color, AppTheme.lightTheme.colorScheme.onSurfaceVariant);
    expect(style?.fontStyle, isNot(FontStyle.italic));
    expect(find.bySemanticsLabel('Nomor HP, belum tersedia'), findsOneWidget);
    expect(find.bySemanticsLabel('NOPEK, belum tersedia'), findsOneWidget);
    expect(find.bySemanticsLabel('Jabatan, belum tersedia'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('role labels for every role', (tester) async {
    expect(ProfilePage.roleLabel('pekerja'), 'Pekerja');
    expect(ProfilePage.roleLabel('manager'), 'Manager');
    expect(ProfilePage.roleLabel(' Pengawas '), 'Pengawas');
    expect(ProfilePage.roleLabel('admin'), 'Admin');
    expect(ProfilePage.roleLabel(''), 'Pengguna');

    for (final (role, label) in const [
      ('pekerja', 'Pekerja'),
      ('manager', 'Manager'),
      ('pengawas', 'Pengawas'),
    ]) {
      await _pump(
        tester,
        user: UserModel(id: 1, name: 'Budi', email: 'b@x.id', role: role),
      );
      expect(find.text(label), findsOneWidget, reason: role);
    }
  });

  group('avatar', () {
    CircleAvatar avatar(WidgetTester tester) =>
        tester.widget<CircleAvatar>(find.byType(CircleAvatar));

    testWidgets('server photo is used', (tester) async {
      await _pump(tester);
      final image = avatar(tester).foregroundImage;
      expect(image, isA<NetworkImage>());
      expect((image! as NetworkImage).url, 'https://example.com/profile.jpg');
      expect(find.byType(Image), findsNothing, reason: 'no bundled photo');
    });

    testWidgets('no photo: initials, never the bundled picture', (
      tester,
    ) async {
      await _pump(tester, user: _minimalUser);
      expect(avatar(tester).foregroundImage, isNull);
      expect(find.text('S'), findsOneWidget);

      await _pump(
        tester,
        user: const UserModel(
          id: 1,
          name: 'Budi Santoso Wijaya',
          email: 'b@x.id',
          role: 'pekerja',
          profilePhoto: 'assets/images/profile.jpg',
        ),
      );
      expect(avatar(tester).foregroundImage, isNull, reason: 'not http(s)');
      expect(find.text('BS'), findsOneWidget);
    });

    testWidgets('photo that fails to load falls back to initials', (
      tester,
    ) async {
      // flutter_test answers every HTTP request with 400, so this image
      // fails to load.
      await _pump(tester);
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('BS'), findsOneWidget);
    });

    test('initials', () {
      expect(ProfileAvatar.initials('budi santoso wijaya'), 'BS');
      expect(ProfileAvatar.initials('  Sari  '), 'S');
      expect(ProfileAvatar.initials(''), '?');
    });
  });

  group('logout', () {
    testWidgets('cancel: onLogout is not called', (tester) async {
      var calls = 0;
      await _pump(tester, onLogout: () => calls++);
      await _tapLogout(tester);
      expect(find.text('Keluar dari akun?'), findsOneWidget);
      expect(
        find.text('Anda perlu masuk kembali untuk menggunakan aplikasi.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();

      expect(calls, 0);
      expect(_logoutEnabled(tester), isTrue);
    });

    testWidgets('Material dialog: destructive filled confirm', (tester) async {
      await _pump(tester);
      await _tapLogout(tester);
      expect(find.byWidgetPredicate((w) => w is AlertDialog), findsOneWidget);
      final confirm = tester.widget<FilledButton>(
        find.ancestor(of: _confirmKeluar, matching: find.byType(FilledButton)),
      );
      expect(
        confirm.style?.backgroundColor?.resolve({}),
        AppTheme.lightTheme.colorScheme.error,
      );
    });

    testWidgets('Cupertino alert on iOS, destructive, no barrier dismiss', (
      tester,
    ) async {
      var calls = 0;
      await _pump(
        tester,
        platform: TargetPlatform.iOS,
        onLogout: () => calls++,
      );
      await _tapLogout(tester);
      expect(find.byType(CupertinoAlertDialog), findsOneWidget);
      expect(
        tester
            .widget<CupertinoDialogAction>(
              find.ancestor(
                of: _confirmKeluar,
                matching: find.byType(CupertinoDialogAction),
              ),
            )
            .isDestructiveAction,
        isTrue,
      );
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(find.byType(CupertinoAlertDialog), findsOneWidget);

      await tester.tap(_confirmKeluar);
      await tester.pumpAndSettle();
      expect(calls, 1);
    });

    testWidgets('confirm: busy while running, cannot run twice', (
      tester,
    ) async {
      final completer = Completer<void>();
      var calls = 0;
      await _pump(
        tester,
        onLogout: () {
          calls++;
          return completer.future;
        },
      );
      await _tapLogout(tester);
      await tester.tap(_confirmKeluar);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(calls, 1);
      expect(find.text('Sedang keluar…'), findsOneWidget);
      expect(_logoutEnabled(tester), isFalse);
      expect(
        find.descendant(
          of: _logoutButton,
          matching: find.byType(CircularProgressIndicator),
        ),
        findsOneWidget,
      );

      // A second tap does nothing while logging out.
      await tester.tap(_logoutButton, warnIfMissed: false);
      await tester.pump();
      expect(find.text('Keluar dari akun?'), findsNothing);
      expect(calls, 1);

      completer.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('a double tap opens only one dialog', (tester) async {
      await _pump(tester);
      await tester.ensureVisible(_logoutButton);
      await tester.pumpAndSettle();
      // Two presses before the next frame, while the button still holds
      // its enabled callback: the page's own guard must block the second.
      final onPressed = tester.widget<FilledButton>(_logoutButton).onPressed!;
      onPressed();
      onPressed();
      await tester.pumpAndSettle();
      expect(find.byWidgetPredicate((w) => w is AlertDialog), findsOneWidget);
    });

    testWidgets('failure reported by the dashboard: button enabled again', (
      tester,
    ) async {
      // The dashboard catches AuthException, shows its snackbar, and returns.
      await _pump(tester, onLogout: () async {});
      await _tapLogout(tester);
      await tester.tap(_confirmKeluar);
      await tester.pumpAndSettle();
      expect(_logoutEnabled(tester), isTrue);
      expect(find.text('Keluar'), findsOneWidget);
    });

    testWidgets('failure thrown: error message, button enabled again', (
      tester,
    ) async {
      await _pump(tester, onLogout: () async => throw StateError('x'));
      await _tapLogout(tester);
      await tester.tap(_confirmKeluar);
      await tester.pumpAndSettle();

      expect(find.text(ProfilePage.logoutFailedMessage), findsOneWidget);
      expect(_logoutEnabled(tester), isTrue);
      expect(find.text('Sedang keluar…'), findsNothing);
    });
  });

  testWidgets('screen reader: combined nodes, header, reading order', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester);

    final labels = [
      'Budi Santoso, Pekerja',
      'Email, budi@example.com',
      'Nomor HP, 08123456789',
      'NOPEK, 123456',
      'Jabatan, Staff',
    ];
    for (final label in labels) {
      expect(find.bySemanticsLabel(label), findsOneWidget, reason: label);
    }
    // Labels are not read separately from their values.
    expect(find.bySemanticsLabel('Email'), findsNothing);
    expect(
      tester.getSemantics(find.text('Informasi akun')),
      isSemantics(isHeader: true),
    );
    expect(
      tester.getSemantics(_logoutButton),
      isSemantics(label: 'Keluar', isButton: true, isEnabled: true),
    );

    final ys = [
      for (final label in labels) find.bySemanticsLabel(label),
      _logoutButton,
    ].map((f) => tester.getTopLeft(f).dy).toList();
    expect(ys, orderedEquals([...ys]..sort()));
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
          testWidgets('${platform.name} ${device.name} @ ${scale}x: long data '
              'fits without clipping', (tester) async {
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

            await _pump(tester, user: _longUser, platform: platform);
            expect(tester.takeException(), isNull);
            expect(
              tester.getTopLeft(find.text('Profil')).dy,
              greaterThanOrEqualTo(device.top),
            );
            expect(
              tester.getSize(find.byType(Card).first).width,
              lessThanOrEqualTo(640),
            );

            // Check every part of the page as it scrolls into view.
            for (final text in [
              _longUser.name,
              _longUser.email,
              _longUser.position!,
              'Belum tersedia',
            ]) {
              await tester.ensureVisible(find.text(text));
              await tester.pumpAndSettle();
              _expectNoClippedText(tester, text);
            }

            // Logout is reachable, large enough, and its dialog fits.
            await tester.ensureVisible(_logoutButton);
            await tester.pumpAndSettle();
            final button = tester.getRect(_logoutButton);
            expect(button.height, greaterThanOrEqualTo(48));
            expect(button.bottom, lessThanOrEqualTo(device.size.height));
            _expectNoClippedText(tester, 'logout');

            await tester.tap(_logoutButton);
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull, reason: 'dialog');
            await tester.tap(find.text('Batal'));
            await tester.pumpAndSettle();
          });
        }
      }
    }
  });
}

/// No paragraph is shorter than its own text (clipped) or ellipsized.
void _expectNoClippedText(WidgetTester tester, String reason) {
  for (final element in find.byType(RichText).evaluate()) {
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

class _Device {
  const _Device(this.name, this.size, this.top, this.bottom);
  final String name;
  final Size size;
  final double top;
  final double bottom;
}
