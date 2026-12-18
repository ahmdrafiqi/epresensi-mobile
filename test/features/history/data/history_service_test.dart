import 'dart:convert';

import 'package:e_presensimobile/features/history/data/history_service.dart';
import 'package:e_presensimobile/features/history/models/attendance_history.dart';
import 'package:e_presensimobile/features/history/models/history_period.dart';
import 'package:e_presensimobile/shared/data/api_client.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

final _range = HistoryDateRange(DateTime(2026, 12, 7), DateTime(2026, 12, 13));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final requests = <http.Request>[];

  setUp(() {
    requests.clear();
    FlutterSecureStorage.setMockInitialValues({
      'auth_session': jsonEncode({
        'token': 'token-1',
        'user': {'id': 1, 'name': 'A', 'email': 'a@b.c', 'role': 'pekerja'},
      }),
    });
  });

  ApiHistoryService service(String body, [int status = 200]) =>
      ApiHistoryService(
        api: ApiClient(
          client: MockClient((request) async {
            requests.add(request);
            return http.Response(body, status);
          }),
        ),
      );

  String payload(List<Object?> days) => jsonEncode({
    'status': 'success',
    'data': {
      'summary': {
        'present': 2,
        'on_time': 1,
        'late': 1,
        'permit': 0,
        'leave': 1,
        'absent': null,
      },
      'days': days,
    },
  });

  test('asks for the range and reads days, newest first', () async {
    final history = await service(
      payload([
        {
          'date': '2026-12-07',
          'check_in_at': '2026-12-07T07:42:10+07:00',
          'check_out_at': null,
          'status': 'terlambat',
          'status_label': 'Terlambat (10m)',
        },
        {'date': '2026-12-08', 'status': 'cuti'},
        {'date': '2026-12-09', 'status': 'x', 'status_label': 'Dinas'},
      ]),
    ).getHistory(_range);

    final request = requests.single;
    expect(request.url.path, endsWith('/attendance/history'));
    expect(request.url.queryParameters, {
      'start_date': '2026-12-07',
      'end_date': '2026-12-13',
    });
    expect(history.summary.present, 2);
    expect(history.summary.permit, 0);
    expect(history.summary.absent, isNull);
    expect(history.days.map((d) => d.date.day), [9, 8, 7]);
    expect(history.days.map((d) => d.label), [
      'Dinas',
      'Cuti',
      'Terlambat (10m)',
    ]);
    expect(history.days.first.status, HistoryStatus.other);
    expect(
      history.days.last.checkIn!.toUtc(),
      DateTime.utc(2026, 12, 7, 0, 42, 10),
    );
    expect(history.days.last.checkOut, isNull);
  });

  test('a missing address is reported as not available yet', () {
    expect(
      service('<html></html>').getHistory(_range),
      throwsA(
        isA<ApiException>().having(
          (e) => e.message,
          'message',
          'Layanan ini belum tersedia di server.',
        ),
      ),
    );
  });

  test('an unexpected shape is an error, not an empty history', () {
    for (final body in [
      '[]',
      '{"data": []}',
      payload([
        {'status': 'izin'},
      ]),
    ]) {
      expect(service(body).getHistory(_range), throwsA(isA<ApiException>()));
    }
  });
}
