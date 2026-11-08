import 'package:e_presensimobile/shared/models/user_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('UserModel parses and serializes profile fields', () {
    final user = UserModel.fromJson({
      'id': 7,
      'name': 'Pengguna',
      'email': 'user@example.com',
      'role': 'karyawan',
      'profile_photo': 'https://example.com/profile.jpg',
      'phone_number': '08123456789',
      'nip_nik': '123456789',
      'position': 'Staff',
    });

    expect(user.profilePhoto, 'https://example.com/profile.jpg');
    expect(user.phoneNumber, '08123456789');
    expect(user.nipNik, '123456789');
    expect(user.position, 'Staff');
    expect(user.toJson(), {
      'id': 7,
      'name': 'Pengguna',
      'email': 'user@example.com',
      'role': 'karyawan',
      'profile_photo': 'https://example.com/profile.jpg',
      'phone_number': '08123456789',
      'nip_nik': '123456789',
      'position': 'Staff',
    });
  });

  test('UserModel accepts responses without optional profile fields', () {
    final user = UserModel.fromJson({
      'id': 7,
      'name': 'Pengguna',
      'email': 'user@example.com',
      'role': 'karyawan',
    });

    expect(user.profilePhoto, isNull);
    expect(user.phoneNumber, isNull);
    expect(user.nipNik, isNull);
    expect(user.position, isNull);
  });
}
