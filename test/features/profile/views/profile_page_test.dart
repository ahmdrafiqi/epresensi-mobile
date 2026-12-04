import 'package:e_presensimobile/app/theme/app_colors.dart';
import 'package:e_presensimobile/features/profile/presentation/screen/profile_page.dart';
import 'package:e_presensimobile/shared/models/user_model.dart';
import 'package:e_presensimobile/shared/widgets/app_page_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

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

void main() {
  testWidgets('menampilkan profil dan menu akun', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProfilePage(user: _user, onLogout: () {}),
        ),
      ),
    );

    final header = tester.widget<AppPageHeader>(
      find.byKey(const ValueKey('profile-header')),
    );
    expect(header.title, 'Profile');
    final sliverAppBar = tester.widget<SliverAppBar>(find.byType(SliverAppBar));
    expect(sliverAppBar.backgroundColor, AppColors.primaryRed);
    expect(
      sliverAppBar.systemOverlayStyle?.statusBarColor,
      AppColors.primaryRed,
    );
    expect(
      tester.widget<Text>(find.text('Profile')).style?.color,
      AppColors.whitePrimary,
    );
    expect(
      tester.widget<Icon>(find.byIcon(Icons.notifications_none_outlined)).color,
      AppColors.whitePrimary,
    );
    expect(find.text('Profile'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_back), findsNothing);
    expect(find.text('Budi Santoso'), findsOneWidget);
    expect(find.text('budi@example.com'), findsOneWidget);
    expect(find.text('08123456789'), findsOneWidget);
    expect(find.text('123456'), findsOneWidget);
    expect(find.text('Staff'), findsOneWidget);
    expect(find.text('Pekerja'), findsNWidgets(2));
    expect(find.text('Ubah Password'), findsOneWidget);
    expect(find.text('Kebijakan Privasi'), findsOneWidget);
    expect(find.text('Keluar'), findsOneWidget);
  });

  testWidgets('header merah meluas hingga area status bar', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              padding: const EdgeInsets.only(top: 24, bottom: 24),
              viewPadding: const EdgeInsets.only(top: 24, bottom: 24),
            ),
            child: Scaffold(
              body: ProfilePage(user: _user, onLogout: () {}),
            ),
          ),
        ),
      ),
    );

    final header = tester.widget<SliverAppBar>(find.byType(SliverAppBar));
    expect(header.primary, isTrue);
    expect(header.systemOverlayStyle?.statusBarColor, AppColors.primaryRed);
    expect(tester.takeException(), isNull);
  });

  testWidgets('banner merah profil mengikuti backdrop dashboard', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProfilePage(user: _user, onLogout: () {}),
        ),
      ),
    );

    final bannerFinder = find.byKey(
      const ValueKey('profile-identity-backdrop'),
    );
    final banner = tester.widget<Container>(bannerFinder);
    final decoration = banner.decoration! as BoxDecoration;

    expect(tester.getSize(bannerFinder).height, 80);
    expect(decoration.color, AppColors.primaryRed);
    expect(
      decoration.borderRadius,
      const BorderRadius.vertical(bottom: Radius.circular(24)),
    );
  });

  testWidgets('menu yang belum tersedia memberi keterangan', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProfilePage(user: _user, onLogout: () {}),
        ),
      ),
    );

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -240));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ubah Password'));
    await tester.pumpAndSettle();

    expect(
      find.text('Ubah Password belum tersedia di aplikasi.'),
      findsOneWidget,
    );
  });

  testWidgets('ikon notifikasi membuka halaman Notifikasi', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProfilePage(user: _user, onLogout: () {}),
        ),
      ),
    );

    await tester.tap(find.byTooltip('Notifikasi'));
    await tester.pumpAndSettle();

    expect(find.text('Belum ada notifikasi'), findsOneWidget);
  });
}
