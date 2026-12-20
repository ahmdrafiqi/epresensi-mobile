import 'dart:async';
import 'dart:convert';

import 'package:e_presensimobile/app/router/app_router.dart';
import 'package:e_presensimobile/app/theme/app_theme.dart';
import 'package:e_presensimobile/features/auth/data/auth_service.dart';
import 'package:e_presensimobile/features/auth/data/password_otp_service.dart';
import 'package:e_presensimobile/features/auth/data/session_store.dart';
import 'package:e_presensimobile/features/auth/models/auth_session.dart';
import 'package:e_presensimobile/features/auth/presentation/forgot_password_screen.dart';
import 'package:e_presensimobile/features/auth/presentation/login_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _EmptyStore implements SessionStore {
  @override
  Future<AuthSession?> readSession() async => null;

  @override
  Future<void> writeSession(AuthSession value) async {}

  @override
  Future<void> clearSession() async {}

  @override
  Future<String?> readRememberedEmail() async => null;

  @override
  Future<void> writeRememberedEmail(String? value) async {}
}

http.Response _ok(Object? data) =>
    http.Response(jsonEncode({'status': 'success', 'data': data}), 200);

http.Response _error(int status, String message) =>
    http.Response(jsonEncode({'message': message}), status);

/// Scripted server: answers per endpoint and records every request.
class _Server {
  final requests = <(String, Object?)>[];
  final replies = <String, FutureOr<http.Response> Function()>{
    'request': () => _ok({'expires_in': 600, 'resend_in': 60}),
    'verify': () => _ok({'reset_token': 'token-1'}),
    'reset': () => _ok(null),
  };

  late final service = PasswordOtpService(
    client: MockClient((request) async {
      final endpoint = request.url.pathSegments.last;
      requests.add((endpoint, jsonDecode(request.body)));
      return replies[endpoint]!();
    }),
  );

  int count(String endpoint) =>
      requests.where((request) => request.$1 == endpoint).length;
}

Finder _field(String key) => find.byKey(ValueKey('otp-$key'));

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  late _Server server;
  late DateTime now;

  setUp(() {
    server = _Server();
    now = DateTime(2026, 12, 19, 8);
  });

  Future<void> pumpScreen(
    WidgetTester tester, {
    TargetPlatform platform = TargetPlatform.android,
    double textScale = 1,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme.copyWith(platform: platform),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: ForgotPasswordScreen(
          initialEmail: 'andi@contoh.com',
          service: server.service,
          now: () => now,
        ),
      ),
    );
  }

  Future<void> tapButton(WidgetTester tester, String label) async {
    final button = find.text(label);
    await tester.ensureVisible(button);
    await tester.pump();
    await tester.tap(button);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  Future<void> goToCode(WidgetTester tester) => tapButton(tester, 'Kirim kode');

  Future<void> goToPassword(WidgetTester tester) async {
    await goToCode(tester);
    await tester.enterText(_field('code'), '048213');
    await tapButton(tester, 'Lanjutkan');
  }

  Future<void> fillPasswords(WidgetTester tester) async {
    await tester.enterText(_field('password'), 'rahasia123');
    await tester.enterText(_field('confirmation'), 'rahasia123');
  }

  /// Removes the screen so its resend timer stops.
  Future<void> close(WidgetTester tester) =>
      tester.pumpWidget(const SizedBox());

  testWidgets('email is validated before anything is sent', (tester) async {
    await pumpScreen(tester);
    await tester.enterText(_field('email'), 'bukan-email');
    await tapButton(tester, 'Kirim kode');

    expect(find.text('Masukkan alamat email yang valid'), findsOneWidget);
    expect(server.requests, isEmpty);
  });

  testWidgets('code: digits only, six required, leading zero kept', (
    tester,
  ) async {
    await pumpScreen(tester);
    await goToCode(tester);
    expect(find.text('Langkah 2 dari 3'), findsOneWidget);

    await tester.enterText(_field('code'), '04a8');
    await tapButton(tester, 'Lanjutkan');
    expect(find.text('Masukkan 6 digit kode dari email'), findsOneWidget);
    expect(server.count('verify'), 0);

    await tester.enterText(_field('code'), '048213');
    await tapButton(tester, 'Lanjutkan');
    expect(server.requests.last.$2, {
      'email': 'andi@contoh.com',
      'code': '048213',
    });
    expect(find.text('Langkah 3 dari 3'), findsOneWidget);
    await close(tester);
  });

  testWidgets('wrong code shows the server message and clears the field', (
    tester,
  ) async {
    server.replies['verify'] = () => _error(422, 'Kode salah.');
    await pumpScreen(tester);
    await goToCode(tester);
    await tester.enterText(_field('code'), '111111');
    await tapButton(tester, 'Lanjutkan');

    expect(find.text('Kode salah.'), findsOneWidget);
    expect(
      tester.widget<TextFormField>(_field('code')).controller!.text,
      isEmpty,
    );
    expect(find.text('Langkah 2 dari 3'), findsOneWidget);
    await close(tester);
  });

  testWidgets('resend unlocks after the wait, also after a pause', (
    tester,
  ) async {
    await pumpScreen(tester);
    await goToCode(tester);
    await tapButton(tester, 'Kirim ulang dalam 60 detik');
    expect(server.count('request'), 1);

    // The app was in the background for a minute: one tick is enough.
    now = now.add(const Duration(seconds: 61));
    await tester.pump(const Duration(seconds: 1));
    await tapButton(tester, 'Kirim ulang kode');

    expect(server.count('request'), 2);
    expect(find.textContaining('Kode baru sudah dikirim'), findsOneWidget);
    expect(find.text('Kirim ulang dalam 60 detik'), findsOneWidget);
    await close(tester);
  });

  testWidgets('back returns to the email; same email reuses the code', (
    tester,
  ) async {
    await pumpScreen(tester);
    await goToCode(tester);
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.text('Langkah 1 dari 3'), findsOneWidget);

    await goToCode(tester);
    expect(find.text('Langkah 2 dari 3'), findsOneWidget);
    expect(server.count('request'), 1);

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pump();
    await tester.enterText(_field('email'), 'lain@contoh.com');
    await goToCode(tester);
    expect(server.count('request'), 2);
    await close(tester);
  });

  testWidgets('new password: length and confirmation are checked', (
    tester,
  ) async {
    await pumpScreen(tester);
    await goToPassword(tester);
    await tester.enterText(_field('password'), 'pendek');
    await tester.enterText(_field('confirmation'), 'berbeda');
    await tapButton(tester, 'Simpan password');

    expect(find.text('Minimal 8 karakter'), findsOneWidget);
    expect(find.text('Password tidak sama'), findsOneWidget);
    expect(server.count('reset'), 0);
    await close(tester);
  });

  testWidgets('refused password offers to start over', (tester) async {
    server.replies['reset'] = () => _error(422, 'Verifikasi kedaluwarsa.');
    await pumpScreen(tester);
    await goToPassword(tester);
    await fillPasswords(tester);
    await tapButton(tester, 'Simpan password');

    expect(find.text('Verifikasi kedaluwarsa.'), findsOneWidget);
    await tapButton(tester, 'Ulangi dari awal');
    expect(find.text('Langkah 1 dari 3'), findsOneWidget);
    await close(tester);
  });

  testWidgets('busy: one request only and back is blocked', (tester) async {
    final pending = Completer<http.Response>();
    server.replies['request'] = () => pending.future;
    await pumpScreen(tester);
    await tester.tap(find.text('Kirim kode'));
    await tester.pump();

    await tester.tap(find.text('Mengirim kode…'));
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(server.count('request'), 1);
    expect(find.byType(ForgotPasswordScreen), findsOneWidget);

    pending.complete(_ok(null));
    await tester.pump();
    await tester.pump();
    expect(find.text('Langkah 2 dari 3'), findsOneWidget);
    await close(tester);
  });

  testWidgets('closing the screen during a request is safe', (tester) async {
    final pending = Completer<http.Response>();
    server.replies['request'] = () => pending.future;
    await pumpScreen(tester);
    await tester.tap(find.text('Kirim kode'));
    await tester.pump();
    await close(tester);
    pending.complete(_ok(null));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    for (final scale in [1.0, 2.0, 3.0]) {
      testWidgets('every step fits a small phone: $platform @ $scale', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await pumpScreen(tester, platform: platform, textScale: scale);
        await goToPassword(tester);
        expect(find.text('Langkah 3 dari 3'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await close(tester);
      });
    }
  }

  group('from Login', () {
    Future<void> openFromLogin(
      WidgetTester tester, {
      bool enabled = ApiConstants.passwordOtpEnabled,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: LoginScreen(
            authService: AuthService(sessionStore: _EmptyStore()),
            passwordOtpService: server.service,
            passwordOtpEnabled: enabled,
          ),
        ),
      );
      await tester.pump();
      await tester.enterText(
        find.byType(TextFormField).first,
        'andi@contoh.com',
      );
      await tester.ensureVisible(find.text('Lupa Password?'));
      await tester.tap(find.text('Lupa Password?'));
      await tester.pumpAndSettle();
    }

    testWidgets('off: keeps the "belum tersedia" message', (tester) async {
      await openFromLogin(tester, enabled: false);
      expect(find.byType(ForgotPasswordScreen), findsNothing);
      expect(
        find.textContaining('Pemulihan password belum tersedia'),
        findsOneWidget,
      );
    });

    testWidgets(
      'default: full flow returns to Login with the email filled in',
      (tester) async {
        await openFromLogin(tester);
        await goToPassword(tester);
        await fillPasswords(tester);
        await tapButton(tester, 'Simpan password');
        await tester.pumpAndSettle();

        expect(server.requests.last.$1, 'reset');
        expect(server.requests.last.$2, {
          'email': 'andi@contoh.com',
          'reset_token': 'token-1',
          'password': 'rahasia123',
          'password_confirmation': 'rahasia123',
        });
        expect(find.byType(ForgotPasswordScreen), findsNothing);
        expect(find.text('andi@contoh.com'), findsOneWidget);
        expect(
          find.text('Password berhasil diganti. Silakan login.'),
          findsOneWidget,
        );
      },
    );
  });
}
