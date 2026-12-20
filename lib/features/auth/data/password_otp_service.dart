import 'dart:async';
import 'dart:convert';

import 'package:e_presensimobile/app/router/app_router.dart';
import 'package:e_presensimobile/features/auth/data/auth_service.dart';
import 'package:http/http.dart' as http;

/// "Lupa password" with a 6-digit code sent by email.
///
/// Contract: `docs/KEBUTUHAN_API_BACKEND.md`, section A4.
class PasswordOtpService {
  static const _defaultResendIn = Duration(seconds: 60);
  static const _defaultExpiresIn = Duration(minutes: 10);

  final http.Client? client;

  const PasswordOtpService({this.client});

  /// Sends (or re-sends) a code. The server answers the same way for unknown
  /// emails, so success does not mean that the account exists.
  Future<PasswordOtpTicket> requestCode(String email) async {
    final payload = await _post(ApiConstants.passwordOtpRequest, {
      'email': email,
    });
    final data = payload['data'];
    final values = data is Map<String, dynamic> ? data : const {};
    return PasswordOtpTicket(
      expiresIn: _seconds(values['expires_in']) ?? _defaultExpiresIn,
      resendIn: _seconds(values['resend_in']) ?? _defaultResendIn,
    );
  }

  /// Checks the code and returns the token needed by [resetPassword].
  Future<String> verifyCode({
    required String email,
    required String code,
  }) async {
    final payload = await _post(ApiConstants.passwordOtpVerify, {
      'email': email,
      'code': code,
    });
    final data = payload['data'];
    final token = data is Map<String, dynamic> ? data['reset_token'] : null;
    if (token is! String || token.trim().isEmpty) {
      throw const PasswordOtpException(
        'Jawaban server tidak lengkap. Coba lagi nanti.',
      );
    }
    return token;
  }

  Future<void> resetPassword({
    required String email,
    required String resetToken,
    required String password,
    required String confirmation,
  }) async {
    await _post(ApiConstants.passwordOtpReset, {
      'email': email,
      'reset_token': resetToken,
      'password': password,
      'password_confirmation': confirmation,
    });
  }

  Future<Map<String, dynamic>> _post(
    String url,
    Map<String, String> body,
  ) async {
    const headers = {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };
    final http.Response response;
    try {
      final uri = Uri.parse(url);
      final encoded = jsonEncode(body);
      final request = client == null
          ? http.post(uri, headers: headers, body: encoded)
          : client!.post(uri, headers: headers, body: encoded);
      response = await request.timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const PasswordOtpException(
        'Server terlalu lama merespons. Periksa koneksi, lalu coba lagi.',
      );
    } on http.ClientException {
      throw const PasswordOtpException(
        'Tidak dapat terhubung ke server. Periksa koneksi, lalu coba lagi.',
      );
    }

    final status = response.statusCode;
    final payload = _decode(response.body);
    if (status >= 200 && status < 300 && payload?['status'] == 'success') {
      return payload!;
    }

    // An older backend without these endpoints; its own answer is in English
    // or a redirect to the website.
    if (const {302, 404, 405}.contains(status)) {
      throw PasswordOtpException(
        'Pemulihan password belum tersedia. Hubungi administrator.',
        statusCode: status,
      );
    }

    throw PasswordOtpException(
      // 5xx messages are technical; show a general one instead.
      (status < 500 ? _message(payload) : null) ??
          (status == 429
              ? 'Terlalu banyak percobaan. Tunggu sebentar, lalu coba lagi.'
              : 'Server sedang bermasalah. Coba lagi nanti.'),
      statusCode: status,
      retryAfter: _seconds(response.headers['retry-after']),
    );
  }

  static Map<String, dynamic>? _decode(String body) {
    try {
      final decoded = jsonDecode(body);
      return decoded is Map<String, dynamic> ? decoded : null;
    } on FormatException {
      return null;
    }
  }

  static String? _message(Map<String, dynamic>? payload) {
    final message = payload?['message'];
    if (message is String && message.trim().isNotEmpty) return message;
    final errors = payload?['errors'];
    if (errors is Map<String, dynamic>) {
      for (final value in errors.values) {
        if (value is List && value.isNotEmpty && value.first is String) {
          return value.first as String;
        }
      }
    }
    return null;
  }

  static Duration? _seconds(Object? value) {
    final seconds = switch (value) {
      final int number => number,
      final String text => int.tryParse(text),
      _ => null,
    };
    return seconds == null || seconds < 0 ? null : Duration(seconds: seconds);
  }
}

/// Result of a code request: how long the code lasts and when a new one may
/// be requested.
class PasswordOtpTicket {
  final Duration expiresIn;
  final Duration resendIn;

  const PasswordOtpTicket({required this.expiresIn, required this.resendIn});
}

class PasswordOtpException extends AuthException {
  /// HTTP status, or `null` when the server was not reached.
  final int? statusCode;
  final Duration? retryAfter;

  const PasswordOtpException(super.message, {this.statusCode, this.retryAfter});

  /// The server refused the data (wrong code, expired token, weak password).
  bool get isRejected => statusCode == 422;

  bool get isRateLimited => statusCode == 429;
}
