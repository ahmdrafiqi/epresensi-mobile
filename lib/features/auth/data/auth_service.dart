import 'dart:async';
import 'dart:convert';

import 'package:e_presensimobile/app/router/app_router.dart';
import 'package:e_presensimobile/features/auth/data/session_store.dart';
import 'package:e_presensimobile/features/auth/models/auth_session.dart';
import 'package:e_presensimobile/shared/models/user_model.dart';
import 'package:http/http.dart' as http;

class AuthService {
  final http.Client? client;
  final SessionStore _sessionStore;

  AuthService({this.client, SessionStore? sessionStore})
    : _sessionStore = sessionStore ?? SecureSessionStore();

  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    final response = await _send(
      () => _post(
        ApiConstants.login,
        headers: const {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'email': email, 'password': password}),
      ),
      networkError:
          'Tidak dapat terhubung ke server. Periksa koneksi dan alamat API.',
    );
    final payload = _decodeResponse(response, operation: 'Login');

    if (payload['status'] != 'success') {
      throw AuthException(
        _errorMessage(payload) ?? 'Server tidak mengonfirmasi login berhasil.',
      );
    }

    final data = payload['data'];
    final rawToken = payload['token'];
    if (data is! Map<String, dynamic>) {
      throw const AuthException('Format data user dari server tidak valid.');
    }
    if (rawToken is! String || rawToken.trim().isEmpty) {
      throw const AuthException(
        'Server tidak mengembalikan token autentikasi yang valid.',
      );
    }

    try {
      return AuthSession(
        user: UserModel.fromJson(data),
        token: rawToken.trim(),
      );
    } on FormatException {
      throw const AuthException(
        'Format data user dari server tidak lengkap atau tidak valid.',
      );
    }
  }

  Future<void> saveSession(AuthSession session) async {
    try {
      await _sessionStore.writeSession(session);
    } on Exception {
      throw const AuthException(
        'Sesi tidak dapat disimpan dengan aman di perangkat.',
      );
    }
  }

  Future<AuthSession?> restoreSession() async {
    AuthSession? session;
    try {
      session = await _sessionStore.readSession();
    } on FormatException {
      await _clearInvalidSession();
      return null;
    } on Exception {
      throw const AuthException(
        'Sesi tersimpan tidak dapat dibaca. Silakan masuk kembali.',
      );
    }

    final restoredSession = session;
    if (restoredSession == null) return null;

    late final http.Response response;
    try {
      response = await _send(
        () => _get(
          ApiConstants.currentUser,
          headers: {
            'Accept': 'application/json',
            'Authorization': 'Bearer ${restoredSession.token}',
          },
        ),
        networkError: 'Tidak dapat memvalidasi sesi ke server.',
      );
    } on _AuthNetworkException {
      return restoredSession;
    }

    if (response.statusCode == 401 || response.statusCode == 403) {
      await _clearInvalidSession();
      return null;
    }

    final payload = _decodeResponse(response, operation: 'Validasi sesi');
    final data = payload['data'];
    if (data is! Map<String, dynamic>) {
      throw const AuthException(
        'Format data user dari server tidak valid saat memvalidasi sesi.',
      );
    }

    try {
      return AuthSession(
        user: UserModel.fromJson(data),
        token: restoredSession.token,
      );
    } on FormatException {
      throw const AuthException(
        'Format data user dari server tidak lengkap atau tidak valid.',
      );
    }
  }

  Future<String?> readRememberedEmail() async {
    try {
      return await _sessionStore.readRememberedEmail();
    } on Exception {
      throw const AuthException(
        'Email tersimpan tidak dapat dibaca dari perangkat.',
      );
    }
  }

  Future<void> saveRememberedEmail(String? email) async {
    try {
      await _sessionStore.writeRememberedEmail(email);
    } on Exception {
      throw const AuthException(
        'Preferensi email tidak dapat disimpan di perangkat.',
      );
    }
  }

  Future<String?> logout() async {
    AuthSession? session;
    try {
      session = await _sessionStore.readSession();
    } on Exception {
      throw const AuthException(
        'Sesi lokal tidak dapat dibaca untuk proses keluar.',
      );
    }

    AuthException? requestError;
    final token = session?.token;
    if (token != null) {
      try {
        final headers = {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        };
        final response = await _send(
          () => _post(ApiConstants.logout, headers: headers),
          networkError: 'Tidak dapat menghubungi server untuk logout.',
        );
        if (response.statusCode < 200 || response.statusCode >= 300) {
          try {
            _decodeResponse(response, operation: 'Logout');
          } on AuthException catch (error) {
            requestError = error;
          }
        }
      } on AuthException catch (error) {
        requestError = error;
      }
    }

    try {
      await _sessionStore.clearSession();
    } on Exception {
      throw const AuthException(
        'Sesi gagal dihapus dari perangkat. Coba keluar kembali.',
      );
    }

    return requestError?.message;
  }

  String? _errorMessage(Map<String, dynamic> payload) {
    final message = payload['message'];
    if (message is String && message.trim().isNotEmpty) {
      return message;
    }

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

  Future<http.Response> _post(
    String url, {
    required Map<String, String> headers,
    String? body,
  }) {
    final uri = Uri.parse(url);
    return client == null
        ? http.post(uri, headers: headers, body: body)
        : client!.post(uri, headers: headers, body: body);
  }

  Future<http.Response> _get(
    String url, {
    required Map<String, String> headers,
  }) {
    final uri = Uri.parse(url);
    return client == null
        ? http.get(uri, headers: headers)
        : client!.get(uri, headers: headers);
  }

  Future<http.Response> _send(
    Future<http.Response> Function() request, {
    required String networkError,
  }) async {
    try {
      return await request().timeout(const Duration(seconds: 15));
    } on StateError catch (error) {
      throw AuthException(error.message);
    } on FormatException {
      throw const AuthException('Alamat API tidak valid.');
    } on TimeoutException {
      throw const _AuthNetworkException(
        'Koneksi ke server melewati batas waktu.',
      );
    } on http.ClientException catch (error) {
      throw _AuthNetworkException('$networkError Detail: ${error.message}');
    }
  }

  Map<String, dynamic> _decodeResponse(
    http.Response response, {
    required String operation,
  }) {
    final isSuccessful =
        response.statusCode >= 200 && response.statusCode < 300;
    late final Map<String, dynamic> payload;

    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Response harus berupa object JSON.');
      }
      payload = decoded;
    } on FormatException {
      if (!isSuccessful) {
        throw AuthException(
          '$operation gagal. Server mengembalikan status ${response.statusCode}.',
        );
      }
      throw AuthException(
        'Format response $operation dari server tidak valid.',
      );
    }

    if (!isSuccessful) {
      throw AuthException(
        _errorMessage(payload) ??
            '$operation gagal. Server mengembalikan status ${response.statusCode}.',
      );
    }
    return payload;
  }

  Future<void> _clearInvalidSession() async {
    try {
      await _sessionStore.clearSession();
    } on Exception {
      throw const AuthException(
        'Sesi tidak valid dan gagal dihapus dari perangkat.',
      );
    }
  }
}

class _AuthNetworkException extends AuthException {
  const _AuthNetworkException(super.message);
}

class AuthException implements Exception {
  final String message;

  const AuthException(this.message);

  @override
  String toString() => message;
}
