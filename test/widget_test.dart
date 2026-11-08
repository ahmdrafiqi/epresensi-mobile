import 'dart:convert';

import 'package:e_presensimobile/app/router/app_router.dart';
import 'package:e_presensimobile/features/auth/data/auth_service.dart';
import 'package:e_presensimobile/features/auth/models/auth_session.dart';
import 'package:e_presensimobile/features/auth/presentation/login_screen.dart';
import 'package:e_presensimobile/features/auth/data/session_store.dart';
import 'package:e_presensimobile/features/auth/presentation/splash_screen.dart';
import 'package:e_presensimobile/shared/models/user_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _MemorySessionStore implements SessionStore {
  AuthSession? session;
  String? rememberedEmail;

  @override
  Future<AuthSession?> readSession() async => session;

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

Future<void> _loginAs(
  WidgetTester tester,
  String role, {
  required _MemorySessionStore store,
}) async {
  final client = MockClient((request) async {
    expect(request.method, 'POST');
    expect(request.url.toString(), ApiConstants.login);
    expect(request.headers['content-type'], contains('application/json'));
    expect(jsonDecode(request.body), {
      'email': 'user@example.com',
      'password': 'password123',
    });

    final user = {
      'id': 42,
      'name': 'Pengguna Demo',
      'email': 'user@example.com',
      'role': role,
    };
    return http.Response(
      jsonEncode({
        'status': 'success',
        'message': 'Login berhasil.',
        'token': 'test-token',
        'data': user,
      }),
      200,
      headers: {'content-type': 'application/json'},
    );
  });

  await tester.pumpWidget(
    MaterialApp(
      home: LoginScreen(
        authService: AuthService(client: client, sessionStore: store),
      ),
      routes: {
        '/dashboard-karyawan': (_) =>
            const Scaffold(body: Text('Halaman dashboard karyawan')),
        '/dashboard-manager': (_) =>
            const Scaffold(body: Text('Halaman dashboard manager')),
        '/dashboard-pengawas': (_) =>
            const Scaffold(body: Text('Halaman dashboard pengawas')),
      },
    ),
  );

  await tester.enterText(find.byType(TextFormField).at(0), 'user@example.com');
  await tester.enterText(find.byType(TextFormField).at(1), 'password123');
  await tester.tap(find.text('Login'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'splash memvalidasi sesi lalu membuka dashboard berdasarkan role',
    (tester) async {
      const session = AuthSession(
        user: UserModel(
          id: 42,
          name: 'Pengguna Demo',
          email: 'user@example.com',
          role: 'karyawan',
        ),
        token: 'saved-token',
      );
      final store = _MemorySessionStore()..session = session;
      final client = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.toString(), ApiConstants.currentUser);
        expect(request.headers['authorization'], 'Bearer ${session.token}');
        return http.Response(
          jsonEncode({
            'data': {
              'id': 42,
              'name': 'Pengguna Demo',
              'email': 'user@example.com',
              'role': 'manager',
            },
          }),
          200,
        );
      });

      await tester.pumpWidget(
        MaterialApp(
          home: SplashScreen(
            authService: AuthService(client: client, sessionStore: store),
          ),
          routes: {
            AppRoutes.login: (_) => const Scaffold(body: Text('Halaman login')),
            AppRoutes.dashboardManager: (_) =>
                const Scaffold(body: Text('Halaman dashboard manager')),
          },
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Halaman dashboard manager'), findsOneWidget);
    },
  );

  testWidgets('splash memakai sesi tersimpan saat server tidak terjangkau', (
    tester,
  ) async {
    final session = const AuthSession(
      user: UserModel(
        id: 42,
        name: 'Pengguna Demo',
        email: 'user@example.com',
        role: 'karyawan',
      ),
      token: 'saved-token',
    );
    final store = _MemorySessionStore()..session = session;
    final client = MockClient(
      (_) async => throw http.ClientException('Connection refused'),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: SplashScreen(
          authService: AuthService(client: client, sessionStore: store),
        ),
        routes: {
          AppRoutes.login: (_) => const Scaffold(body: Text('Halaman login')),
          AppRoutes.dashboardKaryawan: (_) =>
              const Scaffold(body: Text('Dashboard offline')),
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Dashboard offline'), findsOneWidget);
    expect(store.session?.token, session.token);
  });

  testWidgets('splash menghapus sesi yang ditolak server dan membuka login', (
    tester,
  ) async {
    final store = _MemorySessionStore()
      ..session = const AuthSession(
        user: UserModel(
          id: 42,
          name: 'Pengguna Demo',
          email: 'user@example.com',
          role: 'karyawan',
        ),
        token: 'revoked-token',
      );
    final client = MockClient(
      (_) async => http.Response('{"message":"Unauthenticated."}', 401),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: SplashScreen(
          authService: AuthService(client: client, sessionStore: store),
        ),
        routes: {
          AppRoutes.login: (_) => const Scaffold(body: Text('Halaman login')),
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Halaman login'), findsOneWidget);
    expect(store.session, isNull);
  });

  testWidgets('login mengarahkan karyawan ke dashboard berdasarkan role API', (
    tester,
  ) async {
    final store = _MemorySessionStore();
    await _loginAs(tester, 'karyawan', store: store);

    expect(find.text('Halaman dashboard karyawan'), findsOneWidget);
    expect(store.session?.token, 'test-token');
  });

  testWidgets('login mengarahkan manager ke dashboard berdasarkan role API', (
    tester,
  ) async {
    await _loginAs(tester, 'manager', store: _MemorySessionStore());

    expect(find.text('Halaman dashboard manager'), findsOneWidget);
  });

  testWidgets('login mengarahkan pengawas ke dashboard berdasarkan role API', (
    tester,
  ) async {
    await _loginAs(tester, 'pengawas', store: _MemorySessionStore());

    expect(find.text('Halaman dashboard pengawas'), findsOneWidget);
  });

  testWidgets('menampilkan pesan API saat kredensial ditolak', (tester) async {
    final client = MockClient((_) async {
      return http.Response(
        jsonEncode({'message': 'Email atau password salah'}),
        401,
        headers: {'content-type': 'application/json'},
      );
    });

    await tester.pumpWidget(
      MaterialApp(
        home: LoginScreen(
          authService: AuthService(
            client: client,
            sessionStore: _MemorySessionStore(),
          ),
        ),
      ),
    );

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'user@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'wrong-password');
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();

    expect(find.text('Email atau password salah'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
  });

  testWidgets('menolak role yang tidak memiliki dashboard', (tester) async {
    final client = MockClient((_) async {
      return http.Response(
        jsonEncode({
          'status': 'success',
          'token': 'test-token',
          'data': {
            'id': 42,
            'name': 'Pengguna Demo',
            'email': 'user@example.com',
            'role': 'admin',
          },
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });

    await tester.pumpWidget(
      MaterialApp(
        home: LoginScreen(
          authService: AuthService(
            client: client,
            sessionStore: _MemorySessionStore(),
          ),
        ),
      ),
    );

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'user@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'password123');
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();

    expect(find.text('Role akun tidak didukung: admin.'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
  });

  testWidgets('tidak menyimpan sesi tanpa token dari server', (tester) async {
    final client = MockClient((_) async {
      return http.Response(
        jsonEncode({
          'status': 'success',
          'data': {
            'id': 42,
            'name': 'Pengguna Demo',
            'email': 'user@example.com',
            'role': 'karyawan',
          },
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    final store = _MemorySessionStore();

    await tester.pumpWidget(
      MaterialApp(
        home: LoginScreen(
          authService: AuthService(client: client, sessionStore: store),
        ),
      ),
    );
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'user@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'password123');
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();

    expect(
      find.text('Server tidak mengembalikan token autentikasi yang valid.'),
      findsOneWidget,
    );
    expect(store.session, isNull);
  });
}
