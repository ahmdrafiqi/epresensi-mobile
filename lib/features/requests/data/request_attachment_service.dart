import 'dart:typed_data';

import 'package:e_presensimobile/shared/data/api_client.dart';

/// Downloads the attachment of a request. Failures are [ApiException]s.
abstract interface class RequestAttachmentService {
  Future<Uint8List> download(int requestId);
}

/// Uses `GET /leave-requests/{id}/attachment`, open to the owner and to the
/// people who decide on requests.
class ApiRequestAttachmentService implements RequestAttachmentService {
  final ApiClient _api;

  ApiRequestAttachmentService({ApiClient? api}) : _api = api ?? ApiClient();

  @override
  Future<Uint8List> download(int requestId) =>
      _api.getBytes('/leave-requests/$requestId/attachment');
}
