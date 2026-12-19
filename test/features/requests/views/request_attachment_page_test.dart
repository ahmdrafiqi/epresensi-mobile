import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:e_presensimobile/app/theme/app_theme.dart';
import 'package:e_presensimobile/features/requests/data/request_attachment_service.dart';
import 'package:e_presensimobile/features/requests/views/request_attachment_page.dart';
import 'package:e_presensimobile/shared/data/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGP4z8AAAAMBAQDJ/pLvAAAAAElFTkSuQmCC',
);
final _pdf = ascii.encode('%PDF-1.4 isi');

class _Files implements RequestAttachmentService {
  Uint8List bytes;
  ApiException? failure;
  Completer<void>? gate;

  _Files(this.bytes);

  @override
  Future<Uint8List> download(int requestId) async {
    await gate?.future;
    if (failure case final failure?) throw failure;
    return bytes;
  }
}

Future<void> _pump(WidgetTester tester, _Files files) => tester.pumpWidget(
  MaterialApp(
    theme: AppTheme.lightTheme,
    home: RequestAttachmentPage(
      requestId: 5,
      name: 'surat dokter dengan nama yang sangat panjang sekali.pdf',
      service: files,
      pdfBuilder: (bytes) => Text('PDF ${bytes.length}'),
    ),
  ),
);

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('loading, then an image that can be zoomed', (tester) async {
    final files = _Files(_png)..gate = Completer<void>();
    await _pump(tester, files);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    files.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('a PDF is recognised by its content', (tester) async {
    await _pump(tester, _Files(_pdf));
    await tester.pumpAndSettle();
    expect(find.text('PDF 12'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('a damaged file is explained', (tester) async {
    await _pump(tester, _Files(Uint8List.fromList([1, 2, 3])));
    // Decoding happens outside the fake clock of the test.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Lampiran tidak dapat ditampilkan.'),
      findsOneWidget,
    );
  });

  testWidgets('an error fits 320 dp at 3.0x text and can be retried', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final files = _Files(_png)
      ..failure = const ApiException(
        'Tidak dapat terhubung ke server. Periksa koneksi, lalu coba lagi.',
        kind: ApiErrorKind.noAnswer,
      );
    await _pump(tester, files);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    files.failure = null;
    await tester.ensureVisible(find.text('Coba lagi'));
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.byType(Image), findsOneWidget);
  });

  group('download', () {
    setUp(
      () => FlutterSecureStorage.setMockInitialValues({
        'auth_session': jsonEncode({
          'token': 'token-1',
          'user': {'id': 1, 'name': 'A', 'email': 'a@b.c', 'role': 'manager'},
        }),
      }),
    );

    Future<Uint8List> download(http.Response response) =>
        ApiRequestAttachmentService(
          api: ApiClient(
            client: MockClient((request) async {
              expect(
                request.url.path,
                endsWith('/leave-requests/5/attachment'),
              );
              expect(request.headers['Authorization'], 'Bearer token-1');
              return response;
            }),
          ),
        ).download(5);

    Matcher fails(String text) => throwsA(
      isA<ApiException>().having((e) => e.message, 'message', contains(text)),
    );

    testWidgets('bytes arrive unchanged; other answers are errors', (_) async {
      expect(
        await download(
          http.Response.bytes(
            _png,
            200,
            headers: {'content-type': 'image/png'},
          ),
        ),
        _png,
      );
      await expectLater(
        download(
          http.Response(
            '{"message": "Lampiran tidak ditemukan."}',
            404,
            headers: {'content-type': 'application/json'},
          ),
        ),
        fails('Lampiran tidak ditemukan.'),
      );
      await expectLater(
        download(
          http.Response(
            '<html></html>',
            200,
            headers: {'content-type': 'text/html; charset=UTF-8'},
          ),
        ),
        fails('belum tersedia di server'),
      );
    });
  });
}
