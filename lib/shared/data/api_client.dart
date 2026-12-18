import 'dart:async';
import 'dart:convert';

import 'package:e_presensimobile/app/router/app_router.dart';
import 'package:e_presensimobile/features/auth/data/session_store.dart';
import 'package:http/http.dart' as http;

/// Calls the e-Presensi API as the signed-in user.
///
/// One place for the token, the time limit and error messages. Every failure
/// is an [ApiException] whose message can be shown to the user.
class ApiClient {
  static const _timeout = Duration(seconds: 15);

  final http.Client? client;
  final SessionStore _sessionStore;

  ApiClient({this.client, SessionStore? sessionStore})
    : _sessionStore = sessionStore ?? SecureSessionStore();

  /// [path] starts with a slash, e.g. `/absensi`. Returns the decoded JSON.
  Future<Object?> get(String path, {Map<String, String>? query}) {
    return _send((headers) {
      final uri = _uri(path).replace(queryParameters: query);
      return client == null
          ? http.get(uri, headers: headers)
          : client!.get(uri, headers: headers);
    });
  }

  Future<Object?> post(String path, Map<String, Object?> body) {
    return _send((headers) {
      final uri = _uri(path);
      final encoded = jsonEncode(body);
      final jsonHeaders = {...headers, 'Content-Type': 'application/json'};
      return client == null
          ? http.post(uri, headers: jsonHeaders, body: encoded)
          : client!.post(uri, headers: jsonHeaders, body: encoded);
    });
  }

  static Uri _uri(String path) => Uri.parse('${ApiConstants.baseUrl}$path');

  Future<Object?> _send(
    Future<http.Response> Function(Map<String, String> headers) request,
  ) async {
    final token = await _readToken();
    final http.Response response;
    try {
      response = await request({
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      }).timeout(_timeout);
    } on TimeoutException {
      throw const ApiException(
        'Server terlalu lama merespons. Periksa koneksi, lalu coba lagi.',
        kind: ApiErrorKind.noAnswer,
      );
    } on http.ClientException {
      throw const ApiException(
        'Tidak dapat terhubung ke server. Periksa koneksi, lalu coba lagi.',
        kind: ApiErrorKind.noAnswer,
      );
    }

    final status = response.statusCode;
    if (status == 401) throw const ApiException.signedOut();

    Object? payload;
    var isJson = true;
    try {
      payload = jsonDecode(response.body);
    } on FormatException {
      isJson = false;
    }
    if (status >= 500) {
      throw ApiException(
        'Server sedang bermasalah. Coba lagi nanti.',
        kind: ApiErrorKind.noAnswer,
        serverDetail: _detail(payload),
      );
    }
    // Unknown addresses answer with a redirect to the website, not JSON.
    if (!isJson) {
      throw const ApiException(
        'Layanan ini belum tersedia di server.',
        kind: ApiErrorKind.noAnswer,
      );
    }
    if (status < 200 || status >= 300) {
      throw ApiException(
        _message(payload) ?? 'Permintaan ditolak server ($status).',
        kind: ApiErrorKind.refused,
      );
    }
    return payload;
  }

  Future<String> _readToken() async {
    try {
      final session = await _sessionStore.readSession();
      if (session != null) return session.token;
    } on Exception {
      // Unreadable session: the user has to sign in again.
    }
    throw const ApiException.signedOut();
  }

  static String? _detail(Object? payload) {
    if (payload case {'error_detail': final String detail}) return detail;
    return _message(payload);
  }

  static String? _message(Object? payload) {
    if (payload is! Map<String, dynamic>) return null;
    final message = payload['message'];
    if (message is String && message.trim().isNotEmpty) return message;
    final errors = payload['errors'];
    if (errors is Map<String, dynamic>) {
      for (final value in errors.values) {
        if (value is List && value.isNotEmpty && value.first is String) {
          return value.first as String;
        }
      }
    }
    return null;
  }
}

enum ApiErrorKind {
  /// No usable answer (offline, timeout, server error). A sent change may or
  /// may not have been saved.
  noAnswer,

  /// The server refused the request; nothing was saved.
  refused,

  /// The session ended; the user has to sign in again.
  signedOut,
}

class ApiException implements Exception {
  final String message;
  final ApiErrorKind kind;

  /// Cause of a server error (5xx). May be technical: not for display unless
  /// the caller recognises it.
  final String? serverDetail;

  const ApiException(this.message, {required this.kind, this.serverDetail});

  const ApiException.signedOut()
    : message = 'Sesi Anda sudah berakhir. Silakan login ulang.',
      kind = ApiErrorKind.signedOut,
      serverDetail = null;

  /// The answer has an unexpected shape. A sent change may have been saved.
  const ApiException.unreadable()
    : message = 'Jawaban server tidak dapat dibaca. Coba lagi nanti.',
      kind = ApiErrorKind.noAnswer,
      serverDetail = null;

  @override
  String toString() => message;
}
