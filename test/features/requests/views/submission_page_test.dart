import 'dart:async';

import 'package:e_presensimobile/app/theme/app_theme.dart';
import 'package:e_presensimobile/features/requests/data/leave_request_service.dart';
import 'package:e_presensimobile/features/requests/data/request_attachment_service.dart';
import 'package:e_presensimobile/features/requests/models/leave_request.dart';
import 'package:e_presensimobile/features/requests/views/submission_page.dart';
import 'package:e_presensimobile/shared/data/api_client.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

// Sunday 6 December 2026.
DateTime _today() => DateTime(2026, 12, 6, 9, 15);

/// A valid 1×1 PNG, so image previews decode in tests.
final _pngBytes = Uint8List.fromList(const [
  137, 80, 78, 71, 13, 10, 26, 10, 0, 0, 0, 13, 73, 72, 68, 82, 0, 0, 0, 1, //
  0, 0, 0, 1, 8, 2, 0, 0, 0, 144, 119, 83, 222, 0, 0, 0, 12, 73, 68, 65, 84,
  120, 156, 99, 248, 207, 192, 0, 0, 3, 1, 1, 0, 201, 254, 146, 239, 0, 0, 0,
  0, 73, 69, 78, 68, 174, 66, 96, 130,
]);

PlatformFile _pdf([int size = 1258291]) =>
    PlatformFile(name: 'surat-cuti.pdf', size: size, bytes: Uint8List(0));

PlatformFile _png() =>
    PlatformFile(name: 'surat-dokter.png', size: 2048, bytes: _pngBytes);

const _serverError = ApiException(
  'Server sedang bermasalah. Coba lagi nanti.',
  kind: ApiErrorKind.noAnswer,
);
const _sendErrorText =
    'Server sedang bermasalah. Coba lagi nanti. Isian Anda tetap ada di '
    'formulir.';

/// In-memory server for one employee.
class _FakeService implements LeaveRequestService {
  final mine = <SubmittedRequest>[];
  final sent = <LeaveRequest>[];
  final attachments = <ApiFile?>[];
  ApiException? loadFailure;
  ApiException? sendFailure;
  bool savesBeforeFailing = false;
  Completer<void>? gate;

  _FakeService({this.sendFailure, this.loadFailure});

  @override
  Future<List<SubmittedRequest>> getMine() async {
    if (loadFailure case final failure?) throw failure;
    return [...mine];
  }

  @override
  Future<void> submit(LeaveRequest request, {ApiFile? attachment}) async {
    sent.add(request);
    attachments.add(attachment);
    await gate?.future;
    if (sendFailure == null || savesBeforeFailing) {
      mine.insert(
        0,
        SubmittedRequest(
          id: mine.length + 1,
          request: request,
          status: ApprovalStatus.pending,
        ),
      );
    }
    if (sendFailure case final failure?) throw failure;
  }
}

class _FakeFiles implements RequestAttachmentService {
  final opened = <int>[];

  @override
  Future<Uint8List> download(int requestId) async {
    opened.add(requestId);
    return _pngBytes;
  }
}

/// Presses "Kirim pengajuan" and confirms the summary.
Future<void> _send(WidgetTester tester) async {
  await _tap(tester, find.text('Kirim pengajuan'));
  expect(find.text('Kirim pengajuan?'), findsOneWidget);
  // The actions scroll when a tiny screen meets large text.
  await _tap(tester, find.text('Kirim'));
  await tester.pumpAndSettle();
}

Future<void> _pump(
  WidgetTester tester, {
  TargetPlatform platform = TargetPlatform.android,
  SubmissionAttachmentPicker? pickAttachment,
  DateTime Function() now = _today,
  LeaveRequestService? service,
  RequestAttachmentService? files,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.lightTheme.copyWith(platform: platform),
      home: Scaffold(
        body: SubmissionPage(
          pickAttachment: pickAttachment,
          now: now,
          service: service ?? _FakeService(sendFailure: _serverError),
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

Finder _dateField(String label) => find.bySemanticsLabel('$label, wajib diisi');

Finder get _reasonField => find.byType(TextFormField);

/// Opens a date field and confirms the picker's initial date.
Future<void> _acceptPickerDate(
  WidgetTester tester,
  String label, {
  required TargetPlatform platform,
}) async {
  await _tap(tester, _dateField(label));
  await tester.tap(
    find.text(platform == TargetPlatform.iOS ? 'Selesai' : 'OK'),
  );
  await tester.pumpAndSettle();
}

/// Types a date into the Material picker's input mode (US format).
Future<void> _typeMaterialDate(
  WidgetTester tester,
  String label,
  String mmddyyyy,
) async {
  await _tap(tester, _dateField(label));
  await tester.tap(find.byIcon(Icons.edit_outlined));
  await tester.pumpAndSettle();
  await tester.enterText(
    find.descendant(
      of: find.byType(DatePickerDialog),
      matching: find.byType(TextField),
    ),
    mmddyyyy,
  );
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

Future<void> _fillValidForm(
  WidgetTester tester, {
  TargetPlatform platform = TargetPlatform.android,
}) async {
  await _tap(tester, find.text('Cuti'));
  await _acceptPickerDate(tester, 'Tanggal mulai', platform: platform);
  await _acceptPickerDate(tester, 'Tanggal selesai', platform: platform);
  await tester.ensureVisible(_reasonField);
  await tester.enterText(_reasonField, 'Keperluan keluarga');
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('initial state: empty form, no banner, clear disabled', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.text('Pengajuan'), findsOneWidget);
    for (final text in [
      'Cuti',
      'Izin',
      'Pilih file',
      'PDF, JPG, atau PNG. Maksimal 5 MB.',
      'Kirim pengajuan',
      'Kosongkan formulir',
      '0/250',
    ]) {
      await tester.ensureVisible(find.text(text));
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(find.text('Pilih tanggal'), findsNWidgets(2));
    expect(find.textContaining('Durasi'), findsNothing);
    expect(find.textContaining('Pengawas Fungsi'), findsNothing);
    expect(find.byType(DropdownButtonFormField<String>), findsNothing);
    expect(find.text(_sendErrorText), findsNothing);
    expect(
      tester
          .widget<TextButton>(
            find.ancestor(
              of: find.text('Kosongkan formulir'),
              matching: find.byType(TextButton),
            ),
          )
          .onPressed,
      isNull,
    );
  });

  testWidgets('empty submit shows every error and focuses the type field', (
    tester,
  ) async {
    await _pump(tester);
    await _tap(tester, find.text('Kirim pengajuan'));

    for (final message in [
      'Pilih jenis pengajuan.',
      'Pilih tanggal mulai.',
      'Pilih tanggal selesai.',
      'Tuliskan alasan pengajuan.',
    ]) {
      expect(find.text(message), findsOneWidget, reason: message);
    }
    expect(find.text(_sendErrorText), findsNothing);
    expect(
      FocusManager.instance.primaryFocus?.debugLabel,
      'type',
      reason: 'first invalid field is focused',
    );
    // The type field is scrolled into view.
    expect(tester.getTopLeft(find.text('Cuti')).dy, greaterThanOrEqualTo(0));
  });

  testWidgets('first invalid field after a selected type is the start date', (
    tester,
  ) async {
    await _pump(tester);
    await _tap(tester, find.text('Cuti'));
    await _tap(tester, find.text('Kirim pengajuan'));
    expect(find.text('Pilih jenis pengajuan.'), findsNothing);
    expect(FocusManager.instance.primaryFocus?.debugLabel, 'start');
  });

  testWidgets('errors clear as soon as a field is fixed', (tester) async {
    await _pump(tester);
    await _tap(tester, find.text('Kirim pengajuan'));
    await _tap(tester, find.text('Cuti'));
    expect(find.text('Pilih jenis pengajuan.'), findsNothing);

    await _acceptPickerDate(
      tester,
      'Tanggal mulai',
      platform: TargetPlatform.android,
    );
    expect(find.text('Pilih tanggal mulai.'), findsNothing);
    expect(find.text('Pilih tanggal selesai.'), findsOneWidget);
  });

  group('Android', () {
    testWidgets('Material picker: earliest start is today, end ≥ start', (
      tester,
    ) async {
      await _pump(tester);
      await _tap(tester, _dateField('Tanggal mulai'));
      final startPicker = tester.widget<DatePickerDialog>(
        find.byType(DatePickerDialog),
      );
      expect(startPicker.firstDate, DateTime(2026, 12, 6));
      expect(startPicker.lastDate, DateTime(2100));
      expect(startPicker.helpText, 'Tanggal mulai');
      expect(find.byType(CupertinoDatePicker), findsNothing);
      await tester.tap(find.text('8'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('Selasa, 8 Desember 2026'), findsOneWidget);

      await _tap(tester, _dateField('Tanggal selesai'));
      final endPicker = tester.widget<DatePickerDialog>(
        find.byType(DatePickerDialog),
      );
      expect(endPicker.firstDate, DateTime(2026, 12, 8));
      expect(endPicker.initialDate, DateTime(2026, 12, 8));
      await tester.tap(find.text('10'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(find.text('Kamis, 10 Desember 2026'), findsOneWidget);
      expect(find.text('Durasi 3 hari kalender'), findsOneWidget);
    });

    for (final (width, scale, mode) in const [
      (320.0, 3.0, DatePickerEntryMode.calendarOnly),
      (360.0, 3.0, DatePickerEntryMode.calendar),
      (320.0, 2.0, DatePickerEntryMode.calendar),
    ]) {
      testWidgets('picker entry mode at ${width}dp @ ${scale}x is $mode', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width, 640);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        await _pump(tester);
        await _tap(tester, _dateField('Tanggal mulai'));
        expect(
          tester
              .widget<DatePickerDialog>(find.byType(DatePickerDialog))
              .initialEntryMode,
          mode,
        );
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('cancel keeps the previous value', (tester) async {
      await _pump(tester);
      await _tap(tester, _dateField('Tanggal mulai'));
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Pilih tanggal'), findsNWidgets(2));
    });

    testWidgets('moving the start past the end clears the end date', (
      tester,
    ) async {
      await _pump(tester);
      await _typeMaterialDate(tester, 'Tanggal mulai', '12/08/2026');
      await _typeMaterialDate(tester, 'Tanggal selesai', '12/10/2026');
      expect(find.text('Durasi 3 hari kalender'), findsOneWidget);

      await _typeMaterialDate(tester, 'Tanggal mulai', '12/12/2026');
      expect(find.text('Sabtu, 12 Desember 2026'), findsOneWidget);
      expect(find.text('Pilih tanggal'), findsOneWidget);
      expect(find.textContaining('Durasi'), findsNothing);
    });

    testWidgets('duration across month and year change', (tester) async {
      await _pump(tester);
      await _typeMaterialDate(tester, 'Tanggal mulai', '12/30/2026');
      await _typeMaterialDate(tester, 'Tanggal selesai', '01/02/2027');
      expect(find.text('Rabu, 30 Desember 2026'), findsOneWidget);
      expect(find.text('Sabtu, 2 Januari 2027'), findsOneWidget);
      expect(find.text('Durasi 4 hari kalender'), findsOneWidget);
    });

    testWidgets('duration across a leap day', (tester) async {
      await _pump(tester);
      await _typeMaterialDate(tester, 'Tanggal mulai', '02/27/2028');
      await _typeMaterialDate(tester, 'Tanggal selesai', '03/01/2028');
      expect(find.text('Durasi 4 hari kalender'), findsOneWidget);
    });

    testWidgets('a start kept from yesterday never breaks the picker', (
      tester,
    ) async {
      var now = _today();
      await _pump(tester, now: () => now);
      await _acceptPickerDate(
        tester,
        'Tanggal mulai',
        platform: TargetPlatform.android,
      );
      now = now.add(const Duration(days: 2));

      await _tap(tester, _dateField('Tanggal mulai'));
      final picker = tester.widget<DatePickerDialog>(
        find.byType(DatePickerDialog),
      );
      expect(picker.firstDate, DateTime(2026, 12, 8));
      expect(picker.initialDate, DateTime(2026, 12, 8));
      expect(tester.takeException(), isNull);
    });
  });

  group('iOS', () {
    testWidgets('Cupertino wheel in a bottom popup with Batal / Selesai', (
      tester,
    ) async {
      await _pump(tester, platform: TargetPlatform.iOS);
      await _tap(tester, _dateField('Tanggal mulai'));

      expect(find.byType(DatePickerDialog), findsNothing);
      final picker = tester.widget<CupertinoDatePicker>(
        find.byType(CupertinoDatePicker),
      );
      expect(picker.mode, CupertinoDatePickerMode.date);
      expect(picker.minimumDate, DateTime(2026, 12, 6));
      expect(picker.maximumDate, DateTime(2100));
      expect(picker.initialDateTime, DateTime(2026, 12, 6));

      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(find.text('Pilih tanggal'), findsNWidgets(2));

      await _acceptPickerDate(
        tester,
        'Tanggal mulai',
        platform: TargetPlatform.iOS,
      );
      expect(find.text('Minggu, 6 Desember 2026'), findsOneWidget);

      await _tap(tester, _dateField('Tanggal selesai'));
      expect(
        tester
            .widget<CupertinoDatePicker>(find.byType(CupertinoDatePicker))
            .minimumDate,
        DateTime(2026, 12, 6),
      );
      await tester.tap(find.text('Selesai'));
      await tester.pumpAndSettle();
      expect(find.text('Durasi 1 hari kalender'), findsOneWidget);
    });

    testWidgets('type uses the Cupertino segmented control', (tester) async {
      await _pump(tester, platform: TargetPlatform.iOS);
      expect(find.byType(CupertinoSlidingSegmentedControl<String>), findsOne);
      expect(find.byType(SegmentedButton<String>), findsNothing);
      await _tap(tester, find.text('Izin'));
      expect(
        tester
            .widget<CupertinoSlidingSegmentedControl<String>>(
              find.byType(CupertinoSlidingSegmentedControl<String>).first,
            )
            .groupValue,
        'Izin',
      );
    });

    testWidgets('clear form uses a Cupertino alert', (tester) async {
      await _pump(tester, platform: TargetPlatform.iOS);
      await _tap(tester, find.text('Cuti'));
      await _tap(tester, find.text('Kosongkan formulir'));
      expect(find.byType(CupertinoAlertDialog), findsOneWidget);
      await tester.tap(find.text('Kosongkan').last);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<CupertinoSlidingSegmentedControl<String>>(
              find.byType(CupertinoSlidingSegmentedControl<String>),
            )
            .groupValue,
        isNull,
      );
    });

    testWidgets('valid form: a failed request shows an inline error', (
      tester,
    ) async {
      await _pump(tester, platform: TargetPlatform.iOS);
      await _fillValidForm(tester, platform: TargetPlatform.iOS);
      await _send(tester);
      expect(find.text(_sendErrorText), findsOneWidget);
    });
  });

  testWidgets('type: Material segments, selection stays on re-tap', (
    tester,
  ) async {
    await _pump(tester);
    expect(find.byType(SegmentedButton<String>), findsOneWidget);
    await _tap(tester, find.text('Cuti'));
    await _tap(tester, find.text('Cuti'));
    expect(
      tester
          .widget<SegmentedButton<String>>(find.byType(SegmentedButton<String>))
          .selected,
      {'Cuti'},
    );
  });

  testWidgets('large text: type options become a full-width list', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await _pump(tester);
    expect(find.byType(SegmentedButton<String>), findsNothing);
    expect(find.byType(ListTile), findsNWidgets(2));
    await _tap(tester, find.text('Izin'));
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    expect(
      tester
          .widget<ListTile>(
            find.ancestor(
              of: find.text('Izin'),
              matching: find.byType(ListTile),
            ),
          )
          .selected,
      isTrue,
    );
  });

  group('submit', () {
    testWidgets('valid form: inline notice, nothing cleared', (tester) async {
      await _pump(tester, pickAttachment: () async => _pdf());
      await _fillValidForm(tester);
      await _tap(tester, find.text('Pilih file'));
      await _send(tester);

      expect(find.text(_sendErrorText), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      for (final kept in [
        'Minggu, 6 Desember 2026',
        'Keperluan keluarga',
        'surat-cuti.pdf',
      ]) {
        expect(find.text(kept), findsWidgets, reason: kept);
      }
      expect(
        tester
            .widget<SegmentedButton<String>>(
              find.byType(SegmentedButton<String>),
            )
            .selected,
        {'Cuti'},
      );
      for (final error in [
        'Pilih jenis pengajuan.',
        'Pilih tanggal mulai.',
        'Pilih tanggal selesai.',
        'Tuliskan alasan pengajuan.',
      ]) {
        expect(find.text(error), findsNothing);
      }
    });

    testWidgets('editing after a valid submit hides the notice', (
      tester,
    ) async {
      await _pump(tester);
      await _fillValidForm(tester);
      await _send(tester);
      expect(find.text(_sendErrorText), findsOneWidget);

      await _tap(tester, find.text('Izin'));
      expect(find.text(_sendErrorText), findsNothing);
    });

    testWidgets('whitespace-only reason is rejected', (tester) async {
      await _pump(tester);
      await _tap(tester, find.text('Cuti'));
      await _acceptPickerDate(
        tester,
        'Tanggal mulai',
        platform: TargetPlatform.android,
      );
      await _acceptPickerDate(
        tester,
        'Tanggal selesai',
        platform: TargetPlatform.android,
      );
      await tester.enterText(_reasonField, '   ');
      await _tap(tester, find.text('Kirim pengajuan'));

      expect(find.text('Tuliskan alasan pengajuan.'), findsOneWidget);
      expect(find.text(_sendErrorText), findsNothing);
      expect(FocusManager.instance.primaryFocus?.debugLabel, 'reason');
    });
  });

  group('sending', () {
    testWidgets('success: form cleared, request listed as waiting', (
      tester,
    ) async {
      final service = _FakeService();
      await _pump(tester, service: service);
      expect(find.text('Belum ada pengajuan.'), findsOneWidget);
      await _fillValidForm(tester);
      await _send(tester);

      expect(service.sent, [
        LeaveRequest(
          type: 'Cuti Tahunan',
          from: DateTime(2026, 12, 6),
          to: DateTime(2026, 12, 6),
          reason: 'Keperluan keluarga',
        ),
      ]);
      expect(
        find.text('Pengajuan terkirim dan menunggu persetujuan.'),
        findsOneWidget,
      );
      expect(find.text('Pilih tanggal'), findsNWidgets(2));
      expect(find.text('Cuti Tahunan'), findsOneWidget);
      expect(find.text('6 Desember 2026'), findsOneWidget);
    });

    testWidgets('Izin asks for the kind of permit', (tester) async {
      final service = _FakeService();
      await _pump(tester, service: service);
      await _fillValidForm(tester);
      expect(find.text('Jenis izin *', findRichText: true), findsNothing);
      await _tap(tester, find.text('Izin'));
      await _tap(tester, find.text('Kirim pengajuan'));
      expect(find.text('Pilih jenis izin.'), findsOneWidget);
      expect(FocusManager.instance.primaryFocus?.debugLabel, 'permit');

      await _tap(tester, find.text('Sakit'));
      expect(find.text('Pilih jenis izin.'), findsNothing);
      await _send(tester);
      expect(service.sent.single.type, 'Izin Sakit');
    });

    testWidgets('cancelling the summary sends nothing', (tester) async {
      final service = _FakeService();
      await _pump(tester, service: service);
      await _fillValidForm(tester);
      await _tap(tester, find.text('Kirim pengajuan'));
      expect(
        find.textContaining('Cuti Tahunan, 6 Desember 2026 (1 hari).'),
        findsOneWidget,
      );
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(service.sent, isEmpty);
      expect(find.text('Keperluan keluarga'), findsOneWidget);
    });

    testWidgets('answer lost after saving counts as sent', (tester) async {
      final service = _FakeService(sendFailure: _serverError)
        ..savesBeforeFailing = true;
      await _pump(tester, service: service);
      await _fillValidForm(tester);
      await _send(tester);
      expect(find.text(_sendErrorText), findsNothing);
      expect(
        find.text('Pengajuan terkirim dan menunggu persetujuan.'),
        findsOneWidget,
      );
    });

    testWidgets('busy while sending', (tester) async {
      final service = _FakeService()..gate = Completer<void>();
      await _pump(tester, service: service);
      await _fillValidForm(tester);
      await _tap(tester, find.text('Kirim pengajuan'));
      await tester.tap(find.text('Kirim'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Mengirim pengajuan…'), findsOneWidget);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
      service.gate!.complete();
      await tester.pumpAndSettle();
      expect(service.sent, hasLength(1));
    });

    testWidgets('account without permission is told before filling in', (
      tester,
    ) async {
      await _pump(
        tester,
        service: _FakeService(
          loadFailure: const ApiException(
            'Akses ditolak (test).',
            kind: ApiErrorKind.refused,
          ),
        ),
      );
      expect(find.text('Akses ditolak (test).'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Akses ditolak (test).')).dy,
        lessThan(tester.getTopLeft(find.text('Cuti')).dy),
      );
      expect(find.text('Pengajuan saya'), findsNothing);
    });

    testWidgets('waiting list can be reloaded after an error', (tester) async {
      final service = _FakeService(loadFailure: _serverError);
      await _pump(tester, service: service);
      expect(find.text(_serverError.message), findsOneWidget);
      service.loadFailure = null;
      await _tap(tester, find.text('Coba lagi'));
      expect(find.text('Belum ada pengajuan.'), findsOneWidget);
    });

    testWidgets('expired session offers to sign in again', (tester) async {
      await _pump(
        tester,
        service: _FakeService(loadFailure: const ApiException.signedOut()),
      );
      expect(find.text('Login ulang'), findsOneWidget);
      expect(find.text('Kirim pengajuan'), findsNothing);
    });

    testWidgets('the picked attachment is sent and mentioned in the summary', (
      tester,
    ) async {
      final service = _FakeService();
      await _pump(tester, service: service, pickAttachment: () async => _png());
      await _fillValidForm(tester);
      await _tap(tester, find.text('Pilih file'));
      await _tap(tester, find.text('Kirim pengajuan'));
      expect(find.textContaining('(1 hari) dengan lampiran.'), findsOneWidget);
      await tester.tap(find.text('Kirim'));
      await tester.pumpAndSettle();
      expect(service.attachments.single!.name, 'surat-dokter.png');
      expect(service.attachments.single!.bytes, _pngBytes);
      expect(find.text('Pilih file'), findsOneWidget);
    });
  });

  group('Pengajuan saya', () {
    SubmittedRequest item(
      int day, [
      ApprovalStatus status = ApprovalStatus.pending,
    ]) => SubmittedRequest(
      id: day,
      request: LeaveRequest(
        type: 'Izin Sakit',
        from: DateTime(2026, 12, day),
        to: DateTime(2026, 12, day + 1),
        reason: 'Alasan $day',
      ),
      status: status,
      reviewerName: status == ApprovalStatus.pending ? null : 'Pengawas A',
      reviewNote: status == ApprovalStatus.rejected ? 'Jadwal penuh' : null,
      attachmentName: status == ApprovalStatus.rejected ? 'surat.pdf' : null,
    );

    testWidgets('status, reviewer, note and attachment', (tester) async {
      final service = _FakeService()
        ..mine.addAll([
          item(10),
          item(12, ApprovalStatus.approved),
          item(14, ApprovalStatus.rejected),
        ]);
      await _pump(tester, service: service);
      for (final text in [
        'Menunggu',
        'Disetujui',
        'Ditolak',
        '14 Desember 2026 – 15 Desember 2026',
        'Catatan: Jadwal penuh',
        'Lampiran: surat.pdf',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      expect(find.text('Diputuskan oleh Pengawas A'), findsNWidgets(2));
      expect(find.text('Lihat semua'), findsNothing);
    });

    testWidgets('the attachment opens; only rows that have one', (
      tester,
    ) async {
      final service = _FakeService()
        ..mine.addAll([item(10), item(14, ApprovalStatus.rejected)]);
      final files = _FakeFiles();
      await _pump(tester, service: service, files: files);
      await _tap(tester, find.text('Lihat lampiran'));
      expect(files.opened, [14]);
      expect(find.widgetWithText(AppBar, 'surat.pdf'), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);
    });

    testWidgets('five first, the rest on request', (tester) async {
      final service = _FakeService()
        ..mine.addAll([for (var day = 10; day < 17; day++) item(day)]);
      await _pump(tester, service: service);
      expect(find.text('Menunggu'), findsNWidgets(5));
      await _tap(tester, find.text('Lihat semua'));
      expect(find.text('Menunggu'), findsNWidgets(7));
      await _tap(tester, find.text('Tampilkan lebih sedikit'));
      expect(find.text('Menunggu'), findsNWidgets(5));
    });

    testWidgets('fits 320 dp at 3.0x text', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 3;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final service = _FakeService()
        ..mine.addAll([
          for (var day = 10; day < 17; day++)
            item(day, ApprovalStatus.rejected),
        ]);
      await _pump(tester, service: service);
      await tester.ensureVisible(find.text('Lihat semua'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('reason is limited to 250 characters with a native counter', (
    tester,
  ) async {
    await _pump(tester);
    await tester.enterText(_reasonField, 'a' * 300);
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextFormField>(_reasonField).controller!.text,
      hasLength(250),
    );
    expect(find.text('250/250'), findsOneWidget);
  });

  group('attachment', () {
    testWidgets('PDF: name and size shown, no preview, removable', (
      tester,
    ) async {
      await _pump(tester, pickAttachment: () async => _pdf());
      await _tap(tester, find.text('Pilih file'));

      expect(find.text('surat-cuti.pdf'), findsOneWidget);
      expect(find.text('1,2 MB'), findsOneWidget);
      expect(find.text('Lihat'), findsNothing);
      expect(find.text('Pilih file'), findsNothing);

      await _tap(tester, find.text('Hapus'));
      expect(find.text('surat-cuti.pdf'), findsNothing);
      expect(find.text('Pilih file'), findsOneWidget);
    });

    testWidgets('image: preview opens and closes', (tester) async {
      await _pump(tester, pickAttachment: () async => _png());
      await _tap(tester, find.text('Pilih file'));
      expect(find.text('2 KB'), findsOneWidget);

      await _tap(tester, find.text('Lihat'));
      expect(find.byType(Image), findsOneWidget);
      expect(find.text('surat-dokter.png'), findsNWidgets(2));
      await tester.tap(find.text('Tutup'));
      await tester.pumpAndSettle();
      expect(find.byType(Image), findsNothing);
    });

    testWidgets('too large: inline error, then fixed by a valid file', (
      tester,
    ) async {
      var next = _pdf();
      await _pump(tester, pickAttachment: () async => next);
      await _tap(tester, find.text('Pilih file'));

      next = PlatformFile(name: 'terlalu-besar.pdf', size: 5 * 1024 * 1024 + 1);
      await _tap(tester, find.text('Hapus'));
      await _tap(tester, find.text('Pilih file'));

      expect(find.text('Ukuran file maksimal 5 MB.'), findsOneWidget);
      expect(find.text('terlalu-besar.pdf'), findsNothing);
      expect(find.byType(SnackBar), findsNothing);

      // Fixed by picking a valid file.
      next = _pdf();
      await _tap(tester, find.text('Pilih file'));
      expect(find.text('Ukuran file maksimal 5 MB.'), findsNothing);
      expect(find.text('surat-cuti.pdf'), findsOneWidget);
    });

    testWidgets('streamed file over the limit is rejected', (tester) async {
      await _pump(
        tester,
        pickAttachment: () async => PlatformFile(
          name: 'stream.pdf',
          size: 10,
          readStream: Stream.value(List.filled(5 * 1024 * 1024 + 1, 0)),
        ),
      );
      await _tap(tester, find.text('Pilih file'));
      expect(find.text('Ukuran file maksimal 5 MB.'), findsOneWidget);
      expect(find.text('stream.pdf'), findsNothing);
    });

    testWidgets('exactly 5 MB is accepted', (tester) async {
      await _pump(tester, pickAttachment: () async => _pdf(5 * 1024 * 1024));
      await _tap(tester, find.text('Pilih file'));
      expect(find.text('5,0 MB'), findsOneWidget);
    });

    testWidgets('picker failure: inline error', (tester) async {
      await _pump(
        tester,
        pickAttachment: () async => throw PlatformException(code: 'x'),
      );
      await _tap(tester, find.text('Pilih file'));
      expect(
        find.text('Tidak dapat membuka pemilih file. Silakan coba lagi.'),
        findsOneWidget,
      );
    });

    testWidgets('cancelled picker changes nothing', (tester) async {
      await _pump(tester, pickAttachment: () async => null);
      await _tap(tester, find.text('Pilih file'));
      expect(find.text('Pilih file'), findsOneWidget);
      expect(find.text('Ukuran file maksimal 5 MB.'), findsNothing);
    });
  });

  group('clear form', () {
    testWidgets('confirm resets everything; cancel keeps it', (tester) async {
      await _pump(tester, pickAttachment: () async => _pdf());
      await _fillValidForm(tester);
      await _tap(tester, find.text('Pilih file'));

      await _tap(tester, find.text('Kosongkan formulir'));
      expect(find.text('Kosongkan formulir?'), findsOneWidget);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(find.text('surat-cuti.pdf'), findsOneWidget);

      await _tap(tester, find.text('Kosongkan formulir'));
      await tester.tap(find.widgetWithText(FilledButton, 'Kosongkan'));
      await tester.pumpAndSettle();

      expect(find.text('Pilih tanggal'), findsNWidgets(2));
      expect(find.text('surat-cuti.pdf'), findsNothing);
      expect(find.text('Keperluan keluarga'), findsNothing);
      expect(
        tester
            .widget<SegmentedButton<String>>(
              find.byType(SegmentedButton<String>),
            )
            .selected,
        isEmpty,
      );
      expect(find.text('Pilih jenis pengajuan.'), findsNothing);
    });

    testWidgets('clears validation errors too', (tester) async {
      await _pump(tester);
      await _tap(tester, find.text('Cuti'));
      await _tap(tester, find.text('Kirim pengajuan'));
      expect(find.text('Pilih tanggal mulai.'), findsOneWidget);

      await _tap(tester, find.text('Kosongkan formulir'));
      await tester.tap(find.widgetWithText(FilledButton, 'Kosongkan'));
      await tester.pumpAndSettle();
      expect(find.text('Pilih tanggal mulai.'), findsNothing);
    });
  });

  testWidgets('screen reader: labels, buttons, states, reading order', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester);

    expect(
      tester.getSemantics(_dateField('Tanggal mulai')),
      isSemantics(
        label: 'Tanggal mulai, wajib diisi',
        value: 'belum dipilih',
        isButton: true,
        hasTapAction: true,
      ),
    );
    expect(
      find.bySemanticsLabel(RegExp('^Alasan, wajib diisi')),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(RegExp('Jenis pengajuan, wajib diisi')),
      findsOneWidget,
    );
    // Visible labels are not read twice.
    expect(find.bySemanticsLabel('Tanggal mulai *'), findsNothing);
    // The attachment button only says "Pilih file": its label and limits
    // are read before it.
    expect(
      find.bySemanticsLabel(
        RegExp(r'Lampiran \(opsional\)[\s\S]*Maksimal 5 MB\.'),
      ),
      findsOneWidget,
    );

    await _tap(tester, find.text('Cuti'));
    expect(
      tester.getSemantics(find.text('Cuti')),
      isSemantics(isSelected: true),
    );
    expect(
      tester.getSemantics(find.text('Izin')),
      isSemantics(isSelected: false),
    );

    await _acceptPickerDate(
      tester,
      'Tanggal mulai',
      platform: TargetPlatform.android,
    );
    expect(
      tester.getSemantics(_dateField('Tanggal mulai')),
      isSemantics(value: 'Minggu, 6 Desember 2026'),
    );

    await tester.enterText(_reasonField, 'Sakit');
    await _acceptPickerDate(
      tester,
      'Tanggal selesai',
      platform: TargetPlatform.android,
    );
    await _send(tester);
    expect(
      tester.getSemantics(find.text(_sendErrorText)),
      isSemantics(isLiveRegion: true),
    );

    // Visual order matches reading order.
    final ys = [
      find.text('Cuti'),
      _dateField('Tanggal mulai'),
      _dateField('Tanggal selesai'),
      _reasonField,
      find.text('Pilih file'),
      find.text('Kirim pengajuan'),
      find.text(_sendErrorText),
    ].map((f) => tester.getTopLeft(f).dy).toList();
    expect(ys, orderedEquals([...ys]..sort()));
    semantics.dispose();
  });

  testWidgets('error semantics on date fields', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester);
    await _tap(tester, find.text('Kirim pengajuan'));
    expect(
      tester.getSemantics(_dateField('Tanggal mulai')),
      isSemantics(hint: 'Pilih tanggal mulai.'),
    );
    // The type error is its own leaf node, read after the options. (Loose
    // text would become the FormField node's label and be read first.)
    final typeError = tester.getSemantics(find.text('Pilih jenis pengajuan.'));
    expect(typeError.label, 'Pilih jenis pengajuan.');
    expect(typeError.childrenCount, 0);
    semantics.dispose();
  });

  group('layout', () {
    const devices = [
      _Device('iPhone SE', Size(375, 667), 20, 0),
      _Device('iPhone 15 Pro', Size(393, 852), 59, 34),
      _Device('iPhone 15 Pro Max', Size(430, 932), 59, 34),
      _Device('Android 320', Size(320, 568), 24, 48),
      _Device('Android 3-button', Size(360, 640), 24, 48),
      _Device('Android gesture', Size(412, 915), 32, 24),
      _Device('Tablet landscape', Size(1024, 768), 24, 0),
    ];

    for (final platform in const [TargetPlatform.android, TargetPlatform.iOS]) {
      for (final scale in const [1.0, 1.3, 2.0, 3.0]) {
        for (final device in devices) {
          testWidgets('${platform.name} ${device.name} @ ${scale}x: empty, '
              'errors, filled and notice fit without clipping', (tester) async {
            tester.view.physicalSize = device.size;
            tester.view.devicePixelRatio = 1;
            tester.view.padding = FakeViewPadding(
              top: device.top,
              bottom: device.bottom,
            );
            tester.view.viewPadding = FakeViewPadding(
              top: device.top,
              bottom: device.bottom,
            );
            tester.platformDispatcher.textScaleFactorTestValue = scale;
            addTearDown(tester.view.reset);
            addTearDown(
              tester.platformDispatcher.clearTextScaleFactorTestValue,
            );

            await _pump(
              tester,
              platform: platform,
              pickAttachment: () async => _pdf(),
            );
            expect(tester.takeException(), isNull);
            _expectNoClippedText(tester, 'empty');
            _expectTouchTargets(tester);
            expect(
              tester.getTopLeft(find.text('Pengajuan')).dy,
              greaterThanOrEqualTo(device.top),
            );
            expect(
              tester.getSize(find.byType(Form)).width,
              lessThanOrEqualTo(640),
            );

            // Every error state.
            await _tap(tester, find.text('Kirim pengajuan'));
            expect(tester.takeException(), isNull);
            _expectNoClippedText(tester, 'errors');

            // Filled form, attachment, and the not-connected notice.
            await _fillValidForm(tester, platform: platform);
            expect(tester.takeException(), isNull, reason: 'pickers');
            await _tap(tester, find.text('Pilih file'));
            await _send(tester);
            expect(tester.takeException(), isNull);
            _expectNoClippedText(tester, 'filled');
            _expectTouchTargets(tester);

            // The end of the page is reachable.
            await tester.drag(
              find.byType(CustomScrollView),
              const Offset(0, -8000),
            );
            await tester.pumpAndSettle();
            expect(
              tester.getBottomLeft(find.text(_sendErrorText)).dy,
              lessThanOrEqualTo(device.size.height),
            );
          });
        }
      }
    }
  });
}

/// No paragraph is shorter than its own text (clipped) or ellipsized.
void _expectNoClippedText(WidgetTester tester, String reason) {
  for (final element in find.byType(RichText).evaluate()) {
    final paragraph = element.renderObject! as RenderParagraph;
    if (!paragraph.hasSize || !paragraph.attached) continue;
    final textHeight = paragraph.getMaxIntrinsicHeight(paragraph.size.width);
    expect(
      paragraph.size.height,
      greaterThanOrEqualTo(textHeight - 0.5),
      reason: '$reason: clipped "${paragraph.text.toPlainText()}"',
    );
    expect(
      paragraph.didExceedMaxLines,
      isFalse,
      reason: '$reason: truncated "${paragraph.text.toPlainText()}"',
    );
  }
}

/// Buttons, date fields and type options are at least 48dp (44 for the
/// iOS segmented control, its native minimum).
void _expectTouchTargets(WidgetTester tester) {
  for (final button
      in find.byWidgetPredicate((w) => w is ButtonStyleButton).evaluate()) {
    final size = (button.renderObject! as RenderBox).size;
    expect(size.height, greaterThanOrEqualTo(48), reason: '${button.widget}');
    expect(size.width, greaterThanOrEqualTo(48), reason: '${button.widget}');
  }
  for (final label in ['Tanggal mulai', 'Tanggal selesai']) {
    final field = find.descendant(
      of: _dateField(label),
      matching: find.byType(InkWell),
    );
    expect(tester.getSize(field).height, greaterThanOrEqualTo(48));
  }
  for (final label in ['Cuti', 'Izin']) {
    final target = find.ancestor(
      of: find.text(label),
      matching: find.byWidgetPredicate(
        (w) =>
            w is ListTile ||
            w is ButtonStyleButton ||
            w is CupertinoSlidingSegmentedControl,
      ),
    );
    final heights = target.evaluate().map(
      (e) => (e.renderObject! as RenderBox).size.height,
    );
    expect(
      heights.any((h) => h >= 44),
      isTrue,
      reason: '$label target too small: $heights',
    );
  }
}

class _Device {
  const _Device(this.name, this.size, this.top, this.bottom);
  final String name;
  final Size size;
  final double top;
  final double bottom;
}
