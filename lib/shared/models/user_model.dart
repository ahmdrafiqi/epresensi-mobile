class UserModel {
  final int id;
  final String name;
  final String email;
  final String role;
  final String? profilePhoto;
  final String? phoneNumber;
  final String? nopek;
  final String? position;

  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.profilePhoto,
    this.phoneNumber,
    this.nopek,
    this.position,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'role': role,
    'profile_photo': profilePhoto,
    'phone_number': phoneNumber,
    'nopek': nopek,
    'position': position,
  };

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final id = rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '');
    final name = json['name'];
    final email = json['email'];
    final role = json['role'];
    final normalizedRole = role is String ? role.trim().toLowerCase() : '';
    final profilePhoto = _optionalString(json, 'profile_photo');
    final phoneNumber = _optionalString(json, 'phone_number');
    final nopek = _optionalString(json, 'nopek');
    final position = _optionalString(json, 'position');

    if (id == null ||
        name is! String ||
        email is! String ||
        role is! String ||
        name.trim().isEmpty ||
        email.trim().isEmpty ||
        normalizedRole.isEmpty) {
      throw const FormatException(
        'User response must include a valid id, name, email, and role.',
      );
    }

    // Keep older API responses compatible while the app uses the current role.
    final appRole = normalizedRole == 'karyawan' ? 'pekerja' : normalizedRole;
    return UserModel(
      id: id,
      name: name,
      email: email,
      role: appRole,
      profilePhoto: profilePhoto,
      phoneNumber: phoneNumber,
      nopek: nopek,
      position: position,
    );
  }

  static String? _optionalString(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value == null) return null;
    if (value is! String) {
      throw FormatException('User field "$key" must be a string.');
    }

    final trimmedValue = value.trim();
    return trimmedValue.isEmpty ? null : trimmedValue;
  }
}
