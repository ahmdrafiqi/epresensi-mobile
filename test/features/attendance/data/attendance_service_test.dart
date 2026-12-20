import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:e_presensimobile/app/router/app_router.dart';
import 'package:e_presensimobile/features/attendance/data/attendance_service.dart';
import 'package:e_presensimobile/features/attendance/models/attendance_capture.dart';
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
  late File photo;
  late AttendanceEvidence evidence;

  setUp(() {
    requests.clear();
    final folder = Directory.systemTemp.createTempSync('presensi_test');
    addTearDown(() => folder.deleteSync(recursive: true));
    photo = File('${folder.path}/foto.jpg')..writeAsStringSync('isi-foto');
    evidence = AttendanceEvidence(
      photoPath: photo.path,
      photoTakenAt: _wib(19, 7, 59, 30),
      location: AttendanceLocation(
        latitude: -6.2,
        longitude: 106.8,
        accuracyMeters: 8,
        recordedAt: _wib(19, 7, 59),
      ),
    );
  });

  ApiAttendanceService service({
    String? nopek = '0123',
    bool signedIn = true,
  }) => ApiAttendanceService(
    nopek: nopek,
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

  test('work area: read when sent, ignored when missing or unusable', () async {
    http.Response area(Object? value) => json({
      'status': 'success',
      'data': {'check_in_at': null, 'check_out_at': null, 'work_area': value},
    });
    reply = (_) => area({
      'exempt': true,
      'locations': [
        {
          'name': 'Kantor',
          'latitude': 0.551013,
          'longitude': 101.461516,
          'radius_meters': 200,
        },
        {'name': 'Rusak', 'latitude': null},
      ],
    });
    final workArea = (await service().getToday()).workArea!;
    expect(workArea.isExempt, isTrue);
    expect(workArea.locations.single.radiusMeters, 200);

    for (final value in [
      null,
      'x',
      <String, Object>{},
      {'locations': []},
    ]) {
      reply = (_) => area(value);
      expect((await service().getToday()).workArea, isNull);
    }
  });

  for (final (name, path, send) in [
    ('checkIn', '/attendance/check-in', (ApiAttendanceService s) => s.checkIn),
    ('checkOut', '/attendance/check-out', (s) => s.checkOut),
  ]) {
    test('$name uploads the photo and location in one request', () async {
      reply = (_) =>
          status('2026-12-19T07:59:31+07:00', '2026-12-19T16:00:00+07:00');
      final today = await send(service())(evidence);

      final request = requests.single;
      expect(request.method, 'POST');
      expect(request.url.path, endsWith(path));
      expect(request.headers['Authorization'], 'Bearer token-1');
      expect(
        request.headers['content-type'],
        startsWith('multipart/form-data; boundary='),
      );
      final body = latin1.decode(request.bodyBytes);
      for (final (field, value) in [
        ('latitude', '-6.2'),
        ('longitude', '106.8'),
        ('accuracy', '8.0'),
        ('location_recorded_at', '2026-12-19T00:59:00.000Z'),
        ('is_mocked', '0'),
        ('photo_taken_at', '2026-12-19T00:59:30.000Z'),
      ]) {
        expect(body, contains('name="$field"\r\n\r\n$value\r\n'));
      }
      expect(body, contains('name="photo"; filename="presensi.jpg"'));
      expect(body, contains('isi-foto'));
      // The server's own time, not the time of the photo.
      expect(today.checkIn!.toUtc(), _wib(19, 7, 59, 31));
      expect(today.checkOut!.toUtc(), _wib(19, 16, 0));
    });
  }

  test('a photo that is gone or too large is refused with a reason', () async {
    reply = (_) => http.Response('<html>413</html>', 413);
    await expectLater(
      service().checkIn(evidence),
      fails(ApiErrorKind.refused, 'Ukuran file terlalu besar untuk server.'),
    );
    requests.clear();
    photo.deleteSync();
    await expectLater(
      service().checkIn(evidence),
      fails(
        ApiErrorKind.refused,
        'File tidak dapat dibaca. Pilih atau ambil ulang, lalu coba lagi.',
      ),
    );
    expect(requests, isEmpty);
  });

  test('errors are split into refused, no answer and signed out', () async {
    reply = (_) => json({'message': 'Tidak ada data masuk yang aktif.'}, 409);
    await expectLater(
      service().checkOut(evidence),
      fails(ApiErrorKind.refused, 'Tidak ada data masuk yang aktif.'),
    );
    reply = (_) => json({'message': 'x', 'detail': 'SQLSTATE'}, 500);
    await expectLater(
      service().checkOut(evidence),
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
