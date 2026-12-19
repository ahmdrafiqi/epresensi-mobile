import 'dart:convert';

import 'package:e_presensimobile/features/approval/data/approval_service.dart';
import 'package:e_presensimobile/features/approval/models/approval_request.dart';
import 'package:e_presensimobile/shared/data/api_client.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, Object?> _row(int id, String status) => {
  'id': id,
  'employee': 'Budi',
  'nopek': '0123',
  'date_from': '2026-12-21',
  'date_to': '2026-12-22',
  'type': 'Izin Sakit',
  'reason': 'Demam',
  'details': null,
  'status': status,
  'attachment_name': id == 2 ? 'surat.pdf' : null,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final requests = <http.Request>[];

  setUp(() {
    requests.clear();
    FlutterSecureStorage.setMockInitialValues({
      'auth_session': jsonEncode({
        'token': 'token-1',
        'user': {'id': 1, 'name': 'A', 'email': 'a@b.c', 'role': 'manager'},
      }),
    });
  });

  ApiApprovalService service(Object? body, [int status = 200]) =>
      ApiApprovalService(
        api: ApiClient(
          client: MockClient((request) async {
            requests.add(request);
            return http.Response(jsonEncode(body), status);
          }),
        ),
      );

  Matcher fails(ApiErrorKind kind, String text) => throwsA(
    isA<ApiException>()
        .having((e) => e.kind, 'kind', kind)
        .having((e) => e.message, 'message', contains(text)),
  );

  test('getAll reads the list both roles may open', () async {
    final items = await service([
      _row(1, 'Pending'),
      _row(2, 'Approved'),
      _row(3, 'Rejected'),
    ]).getAll();
    expect(requests.single.url.path, endsWith('/absensi/history'));
    expect(items.map((i) => i.id), [1, 2, 3]);
    expect(items.map((i) => i.status), ApprovalStatus.values);
    expect(items.map((i) => i.attachmentName), [null, 'surat.pdf', null]);
    expect(items.first.employeeName, 'Budi');
    expect(items.first.nopek, '0123');
    expect(items.first.request.from, DateTime(2026, 12, 21));
  });

  test('an unknown status is never guessed', () {
    expect(
      service([_row(1, 'Batal')]).getAll(),
      fails(ApiErrorKind.noAnswer, 'tidak dapat dibaca'),
    );
  });

  test('approve and reject post to their own address', () async {
    final api = service({'message': 'ok'});
    await api.decide(7, approve: true);
    await api.decide(8, approve: false, note: 'Bentrok jadwal');
    expect(requests.map((r) => r.method), ['POST', 'POST']);
    expect(requests[0].url.path, endsWith('/absensi/approve/7'));
    expect(jsonDecode(requests[0].body), {'reviewer_notes': null});
    expect(requests[1].url.path, endsWith('/absensi/reject/8'));
    expect(jsonDecode(requests[1].body), {'reviewer_notes': 'Bentrok jadwal'});
  });

  test('a quota refusal keeps its reason although the server says 500', () {
    expect(
      service({
        'message':
            'Gagal memproses permintaan dan memotong kuota. Cek log server '
            'untuk detail.',
        'error_detail': 'Kuota cuti tahunan tidak cukup. Tersisa: 1 hari.',
      }, 500).decide(7, approve: true),
      fails(ApiErrorKind.refused, 'Tersisa: 1 hari.'),
    );
  });

  test('other server errors stay generic', () {
    expect(
      service({
        'message': 'Gagal memproses permintaan dan memotong kuota.',
        'error_detail': 'SQLSTATE[42S22]: Column not found',
      }, 500).decide(7, approve: true),
      fails(ApiErrorKind.noAnswer, 'Server sedang bermasalah'),
    );
  });
}
