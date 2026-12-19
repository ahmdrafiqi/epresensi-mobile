import 'package:e_presensimobile/app/router/app_page_route.dart';
import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:e_presensimobile/features/requests/data/request_attachment_service.dart';
import 'package:e_presensimobile/features/requests/views/request_attachment_page.dart';
import 'package:flutter/material.dart';

/// "Lihat lampiran": opens the attachment of a sent request.
class ViewAttachmentButton extends StatelessWidget {
  final int requestId;
  final String name;

  /// Null uses the server.
  final RequestAttachmentService? service;

  const ViewAttachmentButton({
    super.key,
    required this.requestId,
    required this.name,
    this.service,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton.icon(
        onPressed: () => Navigator.of(context).push(
          AppPageRoute<void>(
            builder: (_) => RequestAttachmentPage(
              requestId: requestId,
              name: name,
              service: service,
            ),
          ),
        ),
        style: TextButton.styleFrom(
          minimumSize: const Size.square(AppSizes.minTouchTarget),
        ),
        icon: const Icon(Icons.attach_file_rounded),
        label: Text('Lihat lampiran', semanticsLabel: 'Lihat lampiran $name'),
      ),
    );
  }
}
