import 'package:e_presensimobile/shared/models/user_model.dart';

class ApiConstants {
  static const _configuredBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const _isReleaseBuild = bool.fromEnvironment('dart.vm.product');

  static String get baseUrl {
    final value = _configuredBaseUrl.isEmpty
        ? (_isReleaseBuild ? '' : 'https://api.sinergi.ftseisiak.com/api')
        : _configuredBaseUrl.trim();
    final uri = Uri.tryParse(value);

    if (uri == null ||
        !uri.hasAuthority ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        (uri.scheme != 'https' &&
            !(!_isReleaseBuild && uri.scheme == 'http')) ||
        uri.hasQuery ||
        uri.hasFragment) {
      throw StateError(
        'API_BASE_URL tidak valid. Gunakan URL HTTPS untuk build rilis.',
      );
    }

    return value.replaceFirst(RegExp(r'/+$'), '');
  }

  static String get login => '$baseUrl/login';
  static String get logout => '$baseUrl/logout';
  static String get currentUser => '$baseUrl/me';
  static String get passwordOtpRequest => '$baseUrl/password-otp/request';
  static String get passwordOtpVerify => '$baseUrl/password-otp/verify';
  static String get passwordOtpReset => '$baseUrl/password-otp/reset';

  /// "Lupa password" with OTP (docs/KEBUTUHAN_API_BACKEND.md, A4). Build with
  /// `--dart-define=PASSWORD_OTP_ENABLED=false` while the server cannot send
  /// email.
  static const passwordOtpEnabled = bool.fromEnvironment(
    'PASSWORD_OTP_ENABLED',
    defaultValue: true,
  );
}

class DashboardRouteArgs {
  final UserModel user;

  const DashboardRouteArgs({required this.user});
}

class AppRoutes {
  static const login = '/login';
  static const dashboardPekerja = '/dashboard-pekerja';
  static const dashboardManager = '/dashboard-manager';
  static const dashboardPengawas = '/dashboard-pengawas';

  static String? dashboardForRole(String role) {
    switch (role.trim().toLowerCase()) {
      case 'pekerja':
        return dashboardPekerja;
      case 'manager':
        return dashboardManager;
      case 'pengawas':
        return dashboardPengawas;
      default:
        return null;
    }
  }
}
