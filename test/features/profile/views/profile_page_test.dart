import 'package:e_presensimobile/features/profile/presentation/screen/profile_page.dart';
import 'package:e_presensimobile/shared/models/user_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _user = UserModel(
  id: 1,
  name: 'Budi Santoso',
  email: 'budi@example.com',
  role: 'karyawan',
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

    expect(find.text('Profile'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_back), findsNothing);
    expect(find.text('Budi Santoso'), findsOneWidget);
    expect(find.text('budi@example.com'), findsOneWidget);
    expect(find.text('08123456789'), findsOneWidget);
    expect(find.text('123456'), findsOneWidget);
    expect(find.text('Staff'), findsOneWidget);
    expect(find.text('Karyawan'), findsNWidgets(2));
    expect(find.text('Ubah Password'), findsOneWidget);
    expect(find.text('Kebijakan Privasi'), findsOneWidget);
    expect(find.text('Keluar'), findsOneWidget);
  });

  testWidgets('menu yang belum tersedia memberi keterangan', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProfilePage(user: _user, onLogout: () {}),
        ),
      ),
    );

    await tester.ensureVisible(find.text('Ubah Password'));
    await tester.tap(find.text('Ubah Password'));
    await tester.pumpAndSettle();

    expect(
      find.text('Ubah Password belum tersedia di aplikasi.'),
      findsOneWidget,
    );
  });
}
