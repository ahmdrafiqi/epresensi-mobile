import 'dart:async';
import 'dart:convert';

import 'package:e_presensimobile/app/router/app_router.dart';
import 'package:e_presensimobile/features/attendance/data/attendance_service.dart';
import 'package:e_presensimobile/features/auth/data/session_store.dart';
import 'package:e_presensimobile/features/auth/models/auth_session.dart';
import 'package:e_presensimobile/shared/data/api_client.dart';
import 'package:e_presensimobile/shared/models/user_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _Store implements SessionStore {
  final bool signedIn;

  _Store({this.signedIn = true});

  @override
  Future<AuthSession?> readSession() async => signedIn
      ? const AuthSession(
          user: UserModel(id: 1, name: 'A', email: 'a@b.c', role: 'pekerja'),
          token: 'token-1',
        )
      : null;

  @override
  Future<void> writeSession(AuthSession session) async {}

  @override
  Future<void> clearSession() async {}

  @override
  Future<String?> readRememberedEmail() async => null;

  @override
  Future<void> writeRememberedEmail(String? email) async {}
}

/// A WIB wall-clock time, whatever the time zone of the test machine.
DateTime _wib(int day, int hour, int minute, [int second = 0]) =>
    DateTime.utc(2026, 12, day, hour - 7, minute, second);

void main() {
  final requests = <http.Request>[];
  late FutureOr<http.Response> Function(http.Request request) reply;
  setUp(requests.clear);

  ApiAttendanceService service({
    String? nopek = '0123',
    DateTime? now,
    bool signedIn = true,
  }) => ApiAttendanceService(
    nopek: nopek,
    now: () => now ?? _wib(19, 8, 0),
    api: ApiClient(
      sessionStore: _Store(signedIn: signedIn),
      client: MockClient((request) async {
        requests.add(request);
        return reply(request);
      }),
    ),
  );

  http.Response json(Object? body, [int status = 200]) =>
      http.Response(jsonEncode(body), status);

  Matcher fails(ApiErrorKind kind, [String? message]) => throwsA(
    isA<ApiException>()
        .having((e) => e.kind, 'kind', kind)
        .having((e) => e.message, 'message', message ?? anything),
  );

  http.Response status(String? checkIn, [String? checkOut]) => json({
    'status': 'success',
    'data': {'check_in_at': checkIn, 'check_out_at': checkOut},
  });

  test('getToday reads the own status with the token', () async {
    reply = (_) =>
        status('2026-12-19T07:42:10+07:00', '2026-12-19T16:05:00+07:00');
    final today = await service().getToday();
    final request = requests.single;
    expect(request.url.toString(), '${ApiConstants.baseUrl}/attendance/today');
    expect(request.headers['Authorization'], 'Bearer token-1');
    expect(today.checkIn!.toUtc(), _wib(19, 7, 42, 10));
    expect(today.checkOut!.toUtc(), _wib(19, 16, 5));
  });

  test('getToday: nothing recorded; times without a zone are WIB', () async {
    reply = (_) => status(null);
    expect((await service().getToday()).checkIn, isNull);
    reply = (_) => status('2026-12-19 07:42:10');
    expect((await service().getToday()).checkIn!.toUtc(), _wib(19, 7, 42, 10));
  });

  test('checkIn sends the server fields and reads the record', () async {
    reply = (request) => request.method == 'GET'
        ? status(null)
        : json({
            'message': 'Clock-in berhasil!',
            'data': {'clock_in_time': '2026-12-19T00:59:30.000000Z'},
          }, 201);
    final today = await service(now: _wib(19, 7, 59, 30)).checkIn();

    expect(requests.last.url.path, endsWith('/clockin'));
    expect(jsonDecode(requests.last.body), {
      'nip': '0123',
      'absent_date': '2026-12-19',
      'absent_time': '07:59:30',
      'device_id': 'E-Presensi Mobile',
    });
    expect(today.checkIn!.toUtc(), _wib(19, 7, 59, 30));
    expect(today.checkOut, isNull);
  });

  test('checkIn is never sent twice: the server would check out', () async {
    reply = (_) => status('2026-12-19T07:00:00+07:00');
    final today = await service().checkIn();
    expect(requests.map((r) => r.method), ['GET']);
    expect(today.checkIn!.toUtc(), _wib(19, 7, 0));
    expect(today.checkOut, isNull);
  });

  test('checkOut posts to clockout', () async {
    reply = (_) => json({
      'data': {
        'clock_in_time': '2026-12-19T00:00:00.000000Z',
        'clock_out_time': '2026-12-19T09:00:00.000000Z',
      },
    });
    final today = await service(now: _wib(19, 16, 0)).checkOut();
    expect(requests.single.url.path, endsWith('/clockout'));
    expect(today.checkOut!.toUtc(), _wib(19, 16, 0));
  });

  test('errors are split into refused, no answer and signed out', () async {
    reply = (_) => json({'message': 'Tidak ada data masuk yang aktif.'}, 404);
    await expectLater(
      service().checkOut(),
      fails(ApiErrorKind.refused, 'Tidak ada data masuk yang aktif.'),
    );
    reply = (_) => json({'message': 'x', 'detail': 'SQLSTATE'}, 500);
    await expectLater(
      service().checkOut(),
      fails(
        ApiErrorKind.noAnswer,
        'Server sedang bermasalah. Coba lagi nanti.',
      ),
    );
    reply = (_) => http.Response('<html>Redirecting</html>', 302);
    await expectLater(
      service().getToday(),
      fails(ApiErrorKind.noAnswer, 'Layanan ini belum tersedia di server.'),
    );
    reply = (_) => throw http.ClientException('offline');
    await expectLater(service().getToday(), fails(ApiErrorKind.noAnswer));
    reply = (_) => json({'message': 'Unauthenticated.'}, 401);
    await expectLater(service().getToday(), fails(ApiErrorKind.signedOut));
  });

  test('nothing is sent without NOPEK or session', () async {
    await expectLater(
      service(nopek: null).getToday(),
      fails(ApiErrorKind.refused),
    );
    await expectLater(
      service(signedIn: false).getToday(),
      fails(ApiErrorKind.signedOut),
    );
    expect(requests, isEmpty);
  });
}
