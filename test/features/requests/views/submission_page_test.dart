import 'dart:typed_data';

import 'package:e_presensimobile/app/theme/app_colors.dart';
import 'package:e_presensimobile/features/requests/views/submission_page.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('form tidak overflow pada layar ponsel sempit', (tester) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: SubmissionPage())),
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('menampilkan form pengajuan dan state lampiran kosong', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: SubmissionPage())),
    );

    expect(find.text('Pengajuan Cuti & Izin'), findsOneWidget);
    expect(find.text('Jenis Pengajuan'), findsOneWidget);
    expect(find.text('Tanggal Mulai'), findsOneWidget);
    expect(find.text('Tanggal Selesai'), findsOneWidget);
    expect(find.text('Alasan Pengajuan'), findsOneWidget);
    expect(find.text('0/250'), findsOneWidget);
    expect(find.text('Unggah Dokumen Pendukung'), findsOneWidget);
    expect(find.text('PDF, JPG, PNG • Maks. 5 MB'), findsOneWidget);
    expect(find.text('Ajukan Pengajuan'), findsOneWidget);
    expect(find.text('Reset Form'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dropdown pengajuan membuka opsi dengan menu membulat', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: SubmissionPage())),
    );

    final dropdown = tester.widget<DropdownButton<String>>(
      find.byType(DropdownButton<String>),
    );
    expect(dropdown.isExpanded, isTrue);
    expect(dropdown.borderRadius, BorderRadius.circular(16));

    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    expect(find.text('Cuti'), findsOneWidget);
    expect(find.text('Izin'), findsOneWidget);
  });

  testWidgets('kalender memakai header merah dan sudut membulat', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: SubmissionPage())),
    );

    await tester.tap(find.byType(TextFormField).first);
    await tester.pumpAndSettle();

    final dialogFinder = find.byType(DatePickerDialog);
    expect(dialogFinder, findsOneWidget);
    final pickerTheme = Theme.of(tester.element(dialogFinder)).datePickerTheme;
    expect(pickerTheme.headerBackgroundColor, AppColors.primaryRed);
    expect(
      pickerTheme.shape,
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    );
  });

  testWidgets('lampiran terpilih dapat dilihat dan dihapus', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SubmissionPage(
            pickAttachment: () async => PlatformFile(
              name: 'surat-cuti.pdf',
              size: 1258291,
              bytes: Uint8List(0),
            ),
          ),
        ),
      ),
    );

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Unggah Dokumen Pendukung'));
    await tester.pumpAndSettle();

    expect(find.text('surat-cuti.pdf'), findsOneWidget);
    expect(find.text('1.2 MB'), findsOneWidget);
    await tester.tap(find.text('Lihat'));
    await tester.pumpAndSettle();
    expect(find.text('Pratinjau PDF belum tersedia.'), findsOneWidget);
    await tester.tap(find.text('Tutup'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Hapus lampiran'));
    await tester.pumpAndSettle();
    expect(find.text('Unggah Dokumen Pendukung'), findsOneWidget);
  });

  testWidgets('menolak lampiran yang lebih besar dari lima MB', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SubmissionPage(
            pickAttachment: () async => PlatformFile(
              name: 'terlalu-besar.pdf',
              size: 5 * 1024 * 1024 + 1,
            ),
          ),
        ),
      ),
    );

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Unggah Dokumen Pendukung'));
    await tester.pumpAndSettle();

    expect(find.text('Ukuran file maksimal 5 MB.'), findsOneWidget);
    expect(find.text('terlalu-besar.pdf'), findsNothing);
  });
}
