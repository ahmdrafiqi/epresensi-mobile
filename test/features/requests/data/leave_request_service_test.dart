import 'dart:convert';

import 'package:e_presensimobile/features/requests/data/leave_request_service.dart';
import 'package:e_presensimobile/features/requests/models/leave_request.dart';
import 'package:e_presensimobile/shared/data/api_client.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, Object?> _row({String status = 'menunggu'}) => {
  'id': 1,
  'type': 'izin_sakit',
  'type_label': 'Izin Sakit',
  'start_date': '2026-12-21',
  'end_date': '2026-12-22',
  'duration_days': 2,
  'reason': 'Demam',
  'attachment_url': null,
  'attachment_name': status == 'menunggu' ? null : 'surat.pdf',
  'status': status,
  'reviewer_name': status == 'menunggu' ? null : 'Pengawas A',
  'review_note': status == 'ditolak' ? 'Jadwal penuh' : null,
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
                ? http.Response(jsonEncode({'data': rows}), 200)
                : http.Response('{"id": 9}', 201);
          }),
        ),
      );

  Matcher refused(String text) => throwsA(
    isA<ApiException>()
        .having((e) => e.kind, 'kind', ApiErrorKind.refused)
        .having((e) => e.message, 'message', contains(text)),
  );

  test('getMine reads waiting and decided requests', () async {
    rows = [_row(), _row(status: 'disetujui'), _row(status: 'ditolak')];
    final mine = await service().getMine();
    expect(requests.single.url.path, endsWith('/leave-requests'));
    expect(requests.single.headers['Authorization'], 'Bearer token-1');
    expect(mine.map((item) => item.request), [_request, _request, _request]);
    expect(mine.map((item) => item.status), [
      ApprovalStatus.pending,
      ApprovalStatus.approved,
      ApprovalStatus.rejected,
    ]);
    expect(mine.first.id, 1);
    expect(mine.first.reviewerName, isNull);
    expect(mine.last.reviewerName, 'Pengawas A');
    expect(mine.last.reviewNote, 'Jadwal penuh');
    expect(mine.last.attachmentName, 'surat.pdf');
  });

  test('an unknown status is an error, never shown as waiting', () async {
    rows = [_row(status: 'lain')];
    await expectLater(service().getMine(), throwsA(isA<ApiException>()));
  });

  test('submit with an attachment uploads it with the fields', () async {
    await service().submit(
      _request,
      attachment: ApiFile(
        field: ApiLeaveRequestService.attachmentField,
        name: 'surat.pdf',
        bytes: utf8.encode('isi-surat'),
      ),
    );
    final body = latin1.decode(requests.last.bodyBytes);
    expect(requests.last.url.path, endsWith('/absensi/approval-requests'));
    expect(body, contains('name="nopek"\r\n\r\n0123\r\n'));
    expect(body, contains('name="date_to"\r\n\r\n2026-12-22\r\n'));
    expect(body, contains('name="attachment"; filename="surat.pdf"'));
    expect(body, contains('isi-surat'));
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
    rows = [_row()];
    await expectLater(
      service().submit(_request),
      refused('sudah menunggu persetujuan'),
    );
    expect(requests.map((r) => r.method), ['GET']);
  });

  test('a rejected request may be sent again', () async {
    rows = [_row(status: 'ditolak')];
    await service().submit(_request);
    expect(requests.last.method, 'POST');
  });

  test('nothing is sent without NOPEK', () async {
    await expectLater(service(nopek: null).getMine(), refused('NOPEK'));
    expect(requests, isEmpty);
  });
}
