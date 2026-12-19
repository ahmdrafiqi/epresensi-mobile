import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:e_presensimobile/features/attendance/widgets/attendance_steps_card.dart';
import 'package:flutter/material.dart';
import 'package:pdfx/pdfx.dart';

/// All pages of a PDF, scrollable and zoomable.
class PdfAttachmentView extends StatefulWidget {
  final Uint8List bytes;

  const PdfAttachmentView({super.key, required this.bytes});

  @override
  State<PdfAttachmentView> createState() => _PdfAttachmentViewState();
}

class _PdfAttachmentViewState extends State<PdfAttachmentView> {
  Directory? _folder;
  late final Future<PdfDocument> _document = _open();
  late final _controller = PdfControllerPinch(document: _document);

  /// Through an own temporary file: pdfx leaves a copy behind in the cache
  /// when it gets the bytes.
  Future<PdfDocument> _open() async {
    final folder = _folder = await Directory.systemTemp.createTemp('lampiran');
    final file = File('${folder.path}/lampiran.pdf');
    await file.writeAsBytes(widget.bytes, flush: true);
    return PdfDocument.openFile(file.path);
  }

  Future<void> _close() async {
    try {
      await (await _document).close();
    } on Object {
      // Never opened; only the file is left.
    }
    try {
      await _folder?.delete(recursive: true);
    } on FileSystemException {
      // Already removed by the system.
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    unawaited(_close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const loader = Center(child: CircularProgressIndicator.adaptive());
    return Semantics(
      label: 'Dokumen PDF',
      child: PdfViewPinch(
        controller: _controller,
        builders: PdfViewPinchBuilders<DefaultBuilderOptions>(
          options: const DefaultBuilderOptions(),
          documentLoaderBuilder: (_) => loader,
          pageLoaderBuilder: (_) => loader,
          errorBuilder: (_, _) => const AttachmentUnreadable(),
        ),
      ),
    );
  }
}

/// Damaged or password-protected file.
class AttachmentUnreadable extends StatelessWidget {
  const AttachmentUnreadable({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(AppSpacing.lg),
        child: AttendanceInlineMessage(
          message:
              'Lampiran tidak dapat ditampilkan. File mungkin rusak atau '
              'dikunci dengan password.',
          tone: AttendanceMessageTone.error,
        ),
      ),
    );
  }
}
