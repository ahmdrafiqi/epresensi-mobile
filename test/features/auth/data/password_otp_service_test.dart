import 'dart:convert';

import 'package:e_presensimobile/app/router/app_router.dart';
import 'package:e_presensimobile/features/auth/data/password_otp_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

PasswordOtpService _service(
  int status,
  Object body, {
  Map<String, String> headers = const {},
  void Function(http.Request request)? onRequest,
}) {
  return PasswordOtpService(
    client: MockClient((request) async {
      onRequest?.call(request);
      return http.Response(
        body is String ? body : jsonEncode(body),
        status,
        headers: headers,
      );
    }),
  );
}

Matcher _fails(String message, {int? status, Duration? retryAfter}) {
  return throwsA(
    isA<PasswordOtpException>()
        .having((e) => e.message, 'message', message)
        .having((e) => e.statusCode, 'statusCode', status)
        .having((e) => e.retryAfter, 'retryAfter', retryAfter),
  );
}

void main() {
  test('requestCode posts the email and reads the durations', () async {
    late http.Request sent;
    final service = _service(200, {
      'status': 'success',
      'data': {'expires_in': 300, 'resend_in': 30},
    }, onRequest: (request) => sent = request);
    final ticket = await service.requestCode('a@b.c');

    expect(sent.url.toString(), ApiConstants.passwordOtpRequest);
    expect(jsonDecode(sent.body), {'email': 'a@b.c'});
    expect(ticket.expiresIn, const Duration(minutes: 5));
    expect(ticket.resendIn, const Duration(seconds: 30));
  });

  test('requestCode uses the agreed defaults without data', () async {
    final service = _service(200, {'status': 'success'});
    final ticket = await service.requestCode('a@b.c');
    expect(ticket.expiresIn, const Duration(minutes: 10));
    expect(ticket.resendIn, const Duration(seconds: 60));
  });

  test('verifyCode sends the code as a string and returns the token', () async {
    late http.Request sent;
    final service = _service(200, {
      'status': 'success',
      'data': {'reset_token': 'token-1'},
    }, onRequest: (request) => sent = request);
    final token = await service.verifyCode(email: 'a@b.c', code: '048213');

    expect(sent.url.toString(), ApiConstants.passwordOtpVerify);
    expect(jsonDecode(sent.body), {'email': 'a@b.c', 'code': '048213'});
    expect(token, 'token-1');
  });

  test('verifyCode refuses a success response without a token', () {
    final service = _service(200, {'status': 'success'});
    expect(
      service.verifyCode(email: 'a@b.c', code: '123456'),
      _fails('Jawaban server tidak lengkap. Coba lagi nanti.'),
    );
  });

  test('resetPassword sends every field of the contract', () async {
    late http.Request sent;
    final service = _service(200, {
      'status': 'success',
    }, onRequest: (request) => sent = request);
    await service.resetPassword(
      email: 'a@b.c',
      resetToken: 'token-1',
      password: 'rahasia123',
      confirmation: 'rahasia123',
    );

    expect(sent.url.toString(), ApiConstants.passwordOtpReset);
    expect(jsonDecode(sent.body), {
      'email': 'a@b.c',
      'reset_token': 'token-1',
      'password': 'rahasia123',
      'password_confirmation': 'rahasia123',
    });
  });

  test('errors: server message, Retry-After, hidden 5xx, offline', () async {
    await expectLater(
      _service(422, {'message': 'Kode salah.'}).requestCode('a@b.c'),
      _fails('Kode salah.', status: 422),
    );
    await expectLater(
      _service(429, '', headers: {'retry-after': '42'}).requestCode('a@b.c'),
      _fails(
        'Terlalu banyak percobaan. Tunggu sebentar, lalu coba lagi.',
        status: 429,
        retryAfter: const Duration(seconds: 42),
      ),
    );
    await expectLater(
      _service(500, {'message': 'SQLSTATE[42S02]'}).requestCode('a@b.c'),
      _fails('Server sedang bermasalah. Coba lagi nanti.', status: 500),
    );
    for (final status in [302, 404, 405]) {
      await expectLater(
        _service(status, {'message': 'Not supported.'}).requestCode('a@b.c'),
        _fails(
          'Pemulihan password belum tersedia. Hubungi administrator.',
          status: status,
        ),
      );
    }
    final offline = PasswordOtpService(
      client: MockClient((_) async => throw http.ClientException('offline')),
    );
    await expectLater(
      offline.requestCode('a@b.c'),
      _fails(
        'Tidak dapat terhubung ke server. Periksa koneksi, lalu coba lagi.',
      ),
    );
  });
}
