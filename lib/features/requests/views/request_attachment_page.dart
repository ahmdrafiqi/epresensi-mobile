import 'dart:convert';
import 'dart:typed_data';

import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:e_presensimobile/features/attendance/widgets/attendance_steps_card.dart';
import 'package:e_presensimobile/features/auth/presentation/sign_in_again.dart';
import 'package:e_presensimobile/features/requests/data/request_attachment_service.dart';
import 'package:e_presensimobile/features/requests/widgets/pdf_attachment_view.dart';
import 'package:e_presensimobile/shared/data/api_client.dart';
import 'package:flutter/material.dart';

/// The attachment of a sent request, zoomable. Nothing is kept on the device:
/// it may be a doctor's letter.
class RequestAttachmentPage extends StatefulWidget {
  final int requestId;
  final String name;
  final RequestAttachmentService? service;

  /// The PDF renderer needs a real device; injectable for tests.
  final Widget Function(Uint8List bytes) pdfBuilder;

  const RequestAttachmentPage({
    super.key,
    required this.requestId,
    required this.name,
    this.service,
    this.pdfBuilder = _pdfView,
  });

  static Widget _pdfView(Uint8List bytes) => PdfAttachmentView(bytes: bytes);

  @override
  State<RequestAttachmentPage> createState() => _RequestAttachmentPageState();
}

class _RequestAttachmentPageState extends State<RequestAttachmentPage> {
  late final RequestAttachmentService _service =
      widget.service ?? ApiRequestAttachmentService();

  /// Both null while loading.
  Uint8List? _bytes;
  ApiException? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final bytes = await _service.download(widget.requestId);
      if (mounted) setState(() => _bytes = bytes);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  /// By content, because the name can be wrong.
  static bool _isPdf(Uint8List bytes) {
    final signature = ascii.encode('%PDF-');
    if (bytes.length < signature.length) return false;
    for (final (index, byte) in signature.indexed) {
      if (bytes[index] != byte) return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _bytes;
    final error = _error;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      body: SafeArea(
        child: error != null
            ? _buildError(error)
            : bytes == null
            ? Center(
                child: Semantics(
                  label: 'Memuat lampiran',
                  child: const CircularProgressIndicator.adaptive(),
                ),
              )
            : _isPdf(bytes)
            ? widget.pdfBuilder(bytes)
            : _buildImage(bytes),
      ),
    );
  }

  Widget _buildImage(Uint8List bytes) {
    return InteractiveViewer(
      maxScale: 6,
      child: SizedBox.expand(
        child: Image(
          // Large photos would need hundreds of megabytes undecimated.
          image: ResizeImage(
            MemoryImage(bytes),
            width: 3000,
            height: 3000,
            policy: ResizeImagePolicy.fit,
          ),
          fit: BoxFit.contain,
          semanticLabel: 'Lampiran ${widget.name}',
          errorBuilder: (_, _, _) => const AttachmentUnreadable(),
        ),
      ),
    );
  }

  Widget _buildError(ApiException error) {
    final signedOut = error.kind == ApiErrorKind.signedOut;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: AttendanceInlineMessage(
        message: error.message,
        tone: AttendanceMessageTone.error,
        actions: [
          TextButton.icon(
            onPressed: signedOut ? () => signInAgain(context) : _load,
            icon: Icon(signedOut ? Icons.login_rounded : Icons.refresh_rounded),
            label: Text(signedOut ? 'Login ulang' : 'Coba lagi'),
          ),
        ],
      ),
    );
  }
}
