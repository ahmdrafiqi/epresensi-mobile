/// Basic email check shared by Login and Lupa password; the server decides.
String? validateEmail(String? value) {
  final email = value?.trim() ?? '';
  if (email.isEmpty) return 'Email wajib diisi';
  if (!email.contains('@') || email.endsWith('@') || email.startsWith('@')) {
    return 'Masukkan alamat email yang valid';
  }
  return null;
}
