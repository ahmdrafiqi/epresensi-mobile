import 'dart:async';
import 'dart:typed_data';

import 'package:e_presensimobile/app/theme/app_theme.dart';
import 'package:e_presensimobile/features/approval/data/approval_service.dart';
import 'package:e_presensimobile/features/approval/models/approval_request.dart';
import 'package:e_presensimobile/features/approval/views/approval_page.dart';
import 'package:e_presensimobile/features/approval/widgets/approval_request_card.dart';
import 'package:e_presensimobile/features/requests/data/request_attachment_service.dart';
import 'package:e_presensimobile/features/requests/models/leave_request.dart';
import 'package:e_presensimobile/shared/data/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

ApprovalRequest _item(
  int id,
  String name, {
  ApprovalStatus status = ApprovalStatus.pending,
  String? nopek,
  int day = 21,
  String? attachment,
}) => ApprovalRequest(
  attachmentName: attachment,
  id: id,
  employeeName: name,
  nopek: nopek ?? '10$id',
  request: LeaveRequest(
    type: LeaveRequest.annualLeave,
    from: DateTime(2026, 12, day),
    to: DateTime(2026, 12, day + 1),
    reason: 'Acara keluarga',
  ),
  status: status,
);

class _FakeFiles implements RequestAttachmentService {
  final opened = <int>[];

  @override
  Future<Uint8List> download(int requestId) async {
    opened.add(requestId);
    throw const ApiException(
      'Lampiran tidak ditemukan.',
      kind: ApiErrorKind.refused,
    );
  }
}

class _FakeService implements ApprovalService {
  List<ApprovalRequest> items;
  ApiException? loadError;
  ApiException? decideError;

  /// Status recorded by the server when a decision arrives.
  ApprovalStatus? recorded;
  Completer<void>? gate;
  final decisions = <(int, bool, String)>[];

  _FakeService(this.items);

  @override
  Future<List<ApprovalRequest>> getAll() async {
    if (loadError case final error?) throw error;
    return items;
  }

  @override
  Future<void> decide(int id, {required bool approve, String note = ''}) async {
    decisions.add((id, approve, note));
    await gate?.future;
    final status =
        recorded ??
        (decideError == null
            ? (approve ? ApprovalStatus.approved : ApprovalStatus.rejected)
            : null);
    if (status != null) {
      items = [
        for (final item in items)
          item.id == id
              ? ApprovalRequest(
                  id: id,
                  employeeName: item.employeeName,
                  nopek: item.nopek,
                  request: item.request,
                  status: status,
                )
              : item,
      ];
    }
    if (decideError case final error?) throw error;
  }
}

Future<void> _pump(
  WidgetTester tester,
  _FakeService service, {
  TargetPlatform platform = TargetPlatform.android,
  RequestAttachmentService? files,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.lightTheme.copyWith(platform: platform),
      home: Scaffold(
        body: ApprovalPage(
          nopek: '999',
          service: service,
          attachmentService: files,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('waiting requests first, decided ones under Selesai', (
    tester,
  ) async {
    await _pump(
      tester,
      _FakeService([
        _item(1, 'Budi', day: 25),
        _item(2, 'Citra', day: 21),
        _item(3, 'Dewi', status: ApprovalStatus.approved),
        _item(4, 'Eko', status: ApprovalStatus.rejected),
      ]),
    );
    expect(
      tester.getTopLeft(find.text('Citra')).dy,
      lessThan(tester.getTopLeft(find.text('Budi')).dy),
    );
    expect(find.text('Dewi'), findsNothing);

    await _tap(tester, find.text('Selesai'));
    expect(find.text('Budi'), findsNothing);
    expect(find.text('Disetujui'), findsOneWidget);
    expect(find.text('Ditolak'), findsOneWidget);
    expect(find.text('Setujui'), findsNothing);
    expect(find.text('Tolak'), findsNothing);
  });

  testWidgets('the attachment can be opened before deciding', (tester) async {
    final files = _FakeFiles();
    await _pump(
      tester,
      _FakeService([
        _item(1, 'Budi', attachment: 'surat dokter.pdf'),
        _item(2, 'Citra', day: 25),
      ]),
      files: files,
    );
    expect(find.text('Lampiran: surat dokter.pdf'), findsOneWidget);
    await _tap(tester, find.text('Lihat lampiran'));
    expect(files.opened, [1]);
    expect(find.text('Lampiran tidak ditemukan.'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Setujui'), findsNWidgets(2));
  });

  testWidgets('approve asks first and then shows the recorded status', (
    tester,
  ) async {
    final service = _FakeService([_item(1, 'Budi')]);
    await _pump(tester, service);

    await _tap(tester, find.text('Setujui'));
    expect(find.textContaining('akan dipotong'), findsOneWidget);
    await _tap(tester, find.text('Batal'));
    expect(service.decisions, isEmpty);

    await _tap(tester, find.text('Setujui'));
    await _tap(tester, find.text('Ya, setujui'));
    expect(service.decisions, [(1, true, '')]);
    expect(find.text('Pengajuan Budi disetujui.'), findsOneWidget);
    expect(
      find.text('Tidak ada pengajuan yang menunggu keputusan.'),
      findsOneWidget,
    );
  });

  testWidgets('reject sends the note and does not mention quota', (
    tester,
  ) async {
    final service = _FakeService([_item(1, 'Budi')]);
    await _pump(tester, service);
    await _tap(tester, find.text('Tolak'));
    expect(find.textContaining('akan dipotong'), findsNothing);
    await tester.enterText(find.byType(TextField), '  Jadwal bentrok ');
    await _tap(tester, find.text('Ya, tolak'));
    expect(service.decisions, [(1, false, 'Jadwal bentrok')]);
    expect(find.text('Pengajuan Budi ditolak.'), findsOneWidget);
  });

  testWidgets('only one decision is sent at a time', (tester) async {
    final service = _FakeService([_item(1, 'Budi'), _item(2, 'Citra', day: 25)])
      ..gate = Completer<void>();
    await _pump(tester, service);
    await _tap(tester, find.text('Setujui').first);
    await tester.tap(find.text('Ya, setujui'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Mengirim keputusan…'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Setujui'))
          .onPressed,
      isNull,
    );
    service.gate!.complete();
    await tester.pumpAndSettle();
    expect(service.decisions, hasLength(1));
  });

  testWidgets('a refusal is shown on the request, which stays waiting', (
    tester,
  ) async {
    await _pump(
      tester,
      _FakeService([_item(1, 'Budi')])
        ..decideError = const ApiException(
          'Kuota cuti tahunan tidak cukup. Tersisa: 1 hari.',
          kind: ApiErrorKind.refused,
        ),
    );
    await _tap(tester, find.text('Setujui'));
    await _tap(tester, find.text('Ya, setujui'));
    expect(
      find.descendant(
        of: find.byType(ApprovalRequestCard),
        matching: find.textContaining('Tersisa: 1 hari.'),
      ),
      findsOneWidget,
    );
    expect(find.text('Setujui'), findsOneWidget);
  });

  testWidgets('somebody else decided first', (tester) async {
    await _pump(
      tester,
      _FakeService([_item(1, 'Budi')])
        ..recorded = ApprovalStatus.rejected
        ..decideError = const ApiException(
          "Permintaan sudah berstatus 'Rejected'.",
          kind: ApiErrorKind.refused,
        ),
    );
    await _tap(tester, find.text('Setujui'));
    await _tap(tester, find.text('Ya, setujui'));
    expect(find.text('Pengajuan Budi sudah ditolak sebelumnya.'), findsOne);
  });

  testWidgets('the request was deleted meanwhile', (tester) async {
    final service = _FakeService([_item(1, 'Budi')])
      ..decideError = const ApiException(
        'Server sedang bermasalah.',
        kind: ApiErrorKind.noAnswer,
      );
    await _pump(tester, service);
    await _tap(tester, find.text('Setujui'));
    service.items = [];
    await _tap(tester, find.text('Ya, setujui'));
    expect(find.text('Pengajuan Budi sudah tidak ada di server.'), findsOne);
  });

  testWidgets('a lost answer is a success when the server recorded it', (
    tester,
  ) async {
    await _pump(
      tester,
      _FakeService([_item(1, 'Budi')])
        ..recorded = ApprovalStatus.approved
        ..decideError = const ApiException(
          'Server terlalu lama merespons.',
          kind: ApiErrorKind.noAnswer,
        ),
    );
    await _tap(tester, find.text('Setujui'));
    await _tap(tester, find.text('Ya, setujui'));
    expect(find.text('Pengajuan Budi disetujui.'), findsOneWidget);
  });

  testWidgets('own request has no decision buttons', (tester) async {
    await _pump(tester, _FakeService([_item(1, 'Saya', nopek: '999')]));
    expect(find.textContaining('pengajuan Anda sendiri'), findsOneWidget);
    expect(find.text('Setujui'), findsNothing);
    expect(find.text('Tolak'), findsNothing);
  });

  testWidgets('load error offers a retry; ended session a new login', (
    tester,
  ) async {
    final service = _FakeService([_item(1, 'Budi')])
      ..loadError = const ApiException(
        'Tidak dapat terhubung ke server.',
        kind: ApiErrorKind.noAnswer,
      );
    await _pump(tester, service);
    expect(find.textContaining('Tidak ada pengajuan'), findsNothing);
    service.loadError = null;
    await _tap(tester, find.text('Coba lagi'));
    expect(find.text('Budi'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await _pump(
      tester,
      _FakeService([])..loadError = const ApiException.signedOut(),
    );
    expect(find.text('Login ulang'), findsOneWidget);
  });

  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    for (final scale in [1.0, 2.0, 3.0]) {
      testWidgets('fits 320dp on ${platform.name} @ ${scale}x', (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        void check(Finder scope) {
          expect(tester.takeException(), isNull);
          for (final element
              in find
                  .descendant(of: scope, matching: find.byType(RichText))
                  .evaluate()) {
            final text = element.renderObject! as RenderParagraph;
            expect(
              text.size.height,
              greaterThanOrEqualTo(
                text.getMaxIntrinsicHeight(text.size.width) - 0.5,
              ),
              reason: text.text.toPlainText(),
            );
          }
          for (final element
              in find
                  .descendant(
                    of: scope,
                    matching: find.byWidgetPredicate(
                      (w) => w is ButtonStyleButton,
                    ),
                  )
                  .evaluate()) {
            expect(element.size!.height, greaterThanOrEqualTo(48));
          }
        }

        await _pump(
          tester,
          _FakeService([_item(1, 'Muhammad Rizky Pratama Wijayakusuma')]),
          platform: platform,
        );
        check(find.byType(ApprovalRequestCard));
        await _tap(tester, find.text('Tolak'));
        check(find.byType(BottomSheet));
        await _tap(tester, find.text('Batal'));
        expect(find.byType(BottomSheet), findsNothing);
      });
    }
  }
}
