import 'dart:convert';

import 'package:e_presensimobile/features/requests/data/leave_request_service.dart';
import 'package:e_presensimobile/features/requests/models/leave_request.dart';
import 'package:e_presensimobile/shared/data/api_client.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, Object?> _row(String nopek, {String type = 'Izin Sakit'}) => {
  'id': 1,
  'employee': 'Nama',
  'nopek': nopek,
  'date_from': '2026-12-21',
  'date_to': '2026-12-22',
  'type': type,
  'reason': 'Demam',
  'status': 'Pending',
};

final _request = LeaveRequest(
  type: LeaveRequest.sickPermit,
  from: DateTime(2026, 12, 21),
  to: DateTime(2026, 12, 22),
  reason: 'Demam',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final requests = <http.Request>[];
  late List<Object?> rows;

  setUp(() {
    requests.clear();
    rows = [];
    FlutterSecureStorage.setMockInitialValues({
      'auth_session': jsonEncode({
        'token': 'token-1',
        'user': {'id': 1, 'name': 'A', 'email': 'a@b.c', 'role': 'pekerja'},
      }),
    });
  });

  ApiLeaveRequestService service({String? nopek = '0123'}) =>
      ApiLeaveRequestService(
        nopek: nopek,
        api: ApiClient(
          client: MockClient((request) async {
            requests.add(request);
            return request.method == 'GET'
                ? http.Response(jsonEncode(rows), 200)
                : http.Response('{"id": 9}', 201);
          }),
        ),
      );

  Matcher refused(String text) => throwsA(
    isA<ApiException>()
        .having((e) => e.kind, 'kind', ApiErrorKind.refused)
        .having((e) => e.message, 'message', contains(text)),
  );

  test('getPending keeps only the own requests', () async {
    rows = [_row('01234'), _row('0123'), _row('999')];
    expect(await service().getPending(), [_request]);
    expect(requests.single.url.path, endsWith('/absensi/approval-requests'));
    expect(requests.single.headers['Authorization'], 'Bearer token-1');
  });

  test('submit sends the fields the server validates', () async {
    await service().submit(_request);
    expect(requests.last.method, 'POST');
    expect(jsonDecode(requests.last.body), {
      'nopek': '0123',
      'type': 'Izin Sakit',
      'date_from': '2026-12-21',
      'date_to': '2026-12-22',
      'reason': 'Demam',
    });
  });

  test('the same request is not sent twice', () async {
    rows = [_row('0123')];
    await expectLater(
      service().submit(_request),
      refused('sudah menunggu persetujuan'),
    );
    expect(requests.map((r) => r.method), ['GET']);
  });

  test('nothing is sent without NOPEK', () async {
    await expectLater(service(nopek: null).getPending(), refused('NOPEK'));
    expect(requests, isEmpty);
  });
}
