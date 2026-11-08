import 'dart:convert';

import 'package:e_presensimobile/app/router/app_router.dart';
import 'package:e_presensimobile/features/auth/data/auth_service.dart';
import 'package:e_presensimobile/features/auth/data/session_store.dart';
import 'package:e_presensimobile/features/auth/models/auth_session.dart';
import 'package:e_presensimobile/shared/models/user_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _MemorySessionStore implements SessionStore {
  AuthSession? session;
  String? rememberedEmail;
  Object? readError;

  @override
  Future<AuthSession?> readSession() async {
    if (readError != null) throw readError!;
    return session;
  }

  @override
  Future<void> writeSession(AuthSession value) async => session = value;

  @override
  Future<void> clearSession() async => session = null;

  @override
  Future<String?> readRememberedEmail() async => rememberedEmail;

  @override
  Future<void> writeRememberedEmail(String? value) async =>
      rememberedEmail = value;
}

AuthSession _session() => const AuthSession(
  user: UserModel(
    id: 7,
    name: 'Pengguna',
    email: 'user@example.com',
    role: 'karyawan',
  ),
  token: 'secret-token',
);

void main() {
  test('restoreSession validates token and refreshes user from API', () async {
    final store = _MemorySessionStore()..session = _session();
    final client = MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.url.toString(), ApiConstants.currentUser);
      expect(request.headers['authorization'], 'Bearer ${_session().token}');
      return http.Response(
        jsonEncode({
          'data': {
            'id': 7,
            'name': 'Pengguna terbaru',
            'email': 'user@example.com',
            'role': 'manager',
          },
        }),
        200,
      );
    });
    final authService = AuthService(client: client, sessionStore: store);

    final restored = await authService.restoreSession();

    expect(restored?.user.name, 'Pengguna terbaru');
    expect(restored?.user.role, 'manager');
    expect(restored?.token, _session().token);
  });

  test(
    'restoreSession clears locally stored session rejected by server',
    () async {
      final store = _MemorySessionStore()..session = _session();
      final client = MockClient((request) async {
        expect(request.url.toString(), ApiConstants.currentUser);
        return http.Response('{"message":"Unauthenticated."}', 401);
      });
      final authService = AuthService(client: client, sessionStore: store);

      final restored = await authService.restoreSession();

      expect(restored, isNull);
      expect(store.session, isNull);
    },
  );

  test('restoreSession clears corrupted local session', () async {
    final store = _MemorySessionStore()..readError = const FormatException();
    final authService = AuthService(sessionStore: store);

    final restored = await authService.restoreSession();

    expect(restored, isNull);
    expect(store.session, isNull);
  });

  test(
    'restoreSession keeps cached session when server is unreachable',
    () async {
      final store = _MemorySessionStore()..session = _session();
      final client = MockClient(
        (_) async => throw http.ClientException('Connection reset by peer'),
      );
      final authService = AuthService(client: client, sessionStore: store);

      final restored = await authService.restoreSession();

      expect(restored?.user.email, _session().user.email);
      expect(restored?.token, _session().token);
      expect(store.session, _session());
    },
  );

  test('logout sends bearer token and clears local session', () async {
    final store = _MemorySessionStore()..session = _session();
    final client = MockClient((request) async {
      expect(request.method, 'POST');
      expect(request.url.toString(), ApiConstants.logout);
      expect(request.headers['authorization'], 'Bearer secret-token');
      return http.Response('', 204);
    });
    final authService = AuthService(client: client, sessionStore: store);

    final warning = await authService.logout();

    expect(warning, isNull);
    expect(store.session, isNull);
  });

  test('logout clears local session when server request fails', () async {
    final store = _MemorySessionStore()..session = _session();
    final client = MockClient((_) async => http.Response('', 503));
    final authService = AuthService(client: client, sessionStore: store);

    final warning = await authService.logout();

    expect(warning, contains('status 503'));
    expect(store.session, isNull);
  });

  test(
    'login parses Laravel response and returns required Sanctum token',
    () async {
      final client = MockClient((request) async {
        expect(jsonDecode(request.body), {
          'email': 'user@example.com',
          'password': 'password123',
        });
        return http.Response(
          jsonEncode({
            'status': 'success',
            'message': 'Login berhasil.',
            'token': 'api-token',
            'data': {
              'id': 7,
              'name': 'Pengguna',
              'email': 'user@example.com',
              'role': 'karyawan',
              'last_login_at': '07 November 2026, 02:00 WIB',
            },
          }),
          200,
        );
      });
      final authService = AuthService(
        client: client,
        sessionStore: _MemorySessionStore(),
      );

      final session = await authService.login(
        email: 'user@example.com',
        password: 'password123',
      );

      expect(session.token, 'api-token');
      expect(session.user.role, 'karyawan');
    },
  );

  test('login rejects a successful response without a token', () async {
    final client = MockClient(
      (_) async => http.Response(
        jsonEncode({
          'status': 'success',
          'data': {
            'id': 7,
            'name': 'Pengguna',
            'email': 'user@example.com',
            'role': 'karyawan',
          },
        }),
        200,
      ),
    );
    final authService = AuthService(
      client: client,
      sessionStore: _MemorySessionStore(),
    );

    await expectLater(
      authService.login(email: 'user@example.com', password: 'password123'),
      throwsA(isA<AuthException>()),
    );
  });

  test('Remember Me email is stored independently from the session', () async {
    final store = _MemorySessionStore();
    final authService = AuthService(sessionStore: store);

    await authService.saveRememberedEmail('user@example.com');

    expect(await authService.readRememberedEmail(), 'user@example.com');
    expect(await authService.restoreSession(), isNull);
  });
}
