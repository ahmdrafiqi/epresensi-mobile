import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:e_presensimobile/app/router/app_router.dart';
import 'package:e_presensimobile/features/auth/data/session_store.dart';
import 'package:http/http.dart' as http;

/// Calls the e-Presensi API as the signed-in user.
///
/// One place for the token, the time limit and error messages. Every failure
/// is an [ApiException] whose message can be shown to the user.
class ApiClient {
  static const _timeout = Duration(seconds: 15);

  /// Photos and documents take longer on a slow connection.
  static const _fileTimeout = Duration(seconds: 60);

  final http.Client? client;
  final SessionStore _sessionStore;

  ApiClient({this.client, SessionStore? sessionStore})
    : _sessionStore = sessionStore ?? SecureSessionStore();

  /// [path] starts with a slash, e.g. `/absensi`. Returns the decoded JSON.
  Future<Object?> get(String path, {Map<String, String>? query}) {
    return _send((headers) {
      final uri = _uri(path).replace(queryParameters: query);
      return client == null
          ? http.get(uri, headers: headers)
          : client!.get(uri, headers: headers);
    });
  }

  /// Downloads a file, e.g. an attachment.
  Future<Uint8List> getBytes(String path) async {
    final response = await _request(
      timeout: _fileTimeout,
      (headers) => client == null
          ? http.get(_uri(path), headers: headers)
          : client!.get(_uri(path), headers: headers),
    );
    final type = response.headers['content-type'] ?? '';
    final isFile = !type.contains('json') && !type.contains('text/html');
    if (response.statusCode == 200 && isFile) return response.bodyBytes;
    _decode(response); // Throws the reason of a refusal.
    throw const ApiException.unreadable();
  }

  Future<Object?> post(String path, Map<String, Object?> body) {
    return _send((headers) {
      final uri = _uri(path);
      final encoded = jsonEncode(body);
      final jsonHeaders = {...headers, 'Content-Type': 'application/json'};
      return client == null
          ? http.post(uri, headers: jsonHeaders, body: encoded)
          : client!.post(uri, headers: jsonHeaders, body: encoded);
    });
  }

  /// Sends [file] with [fields] as `multipart/form-data`.
  Future<Object?> postForm(
    String path, {
    required Map<String, String> fields,
    required ApiFile file,
  }) {
    return _send(timeout: _fileTimeout, (headers) async {
      final request = http.MultipartRequest('POST', _uri(path))
        ..headers.addAll(headers)
        ..fields.addAll(fields)
        ..files.add(await _part(file));
      final sender = client ?? http.Client();
      try {
        return await http.Response.fromStream(await sender.send(request));
      } finally {
        if (client == null) sender.close();
      }
    });
  }

  static Future<http.MultipartFile> _part(ApiFile file) async {
    final ApiFile(:field, :name, :bytes, :path) = file;
    try {
      return bytes != null
          ? http.MultipartFile.fromBytes(field, bytes, filename: name)
          : await http.MultipartFile.fromPath(field, path!, filename: name);
    } on Exception {
      // E.g. the system removed the temporary photo.
      throw const ApiException(
        'File tidak dapat dibaca. Pilih atau ambil ulang, lalu coba lagi.',
        kind: ApiErrorKind.refused,
      );
    }
  }

  static Uri _uri(String path) => Uri.parse('${ApiConstants.baseUrl}$path');

  Future<Object?> _send(
    Future<http.Response> Function(Map<String, String> headers) request, {
    Duration timeout = _timeout,
  }) async => _decode(await _request(request, timeout: timeout));

  Future<http.Response> _request(
    Future<http.Response> Function(Map<String, String> headers) request, {
    Duration timeout = _timeout,
  }) async {
    final token = await _readToken();
    try {
      return await request({
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      }).timeout(timeout);
    } on TimeoutException {
      throw const ApiException(
        'Server terlalu lama merespons. Periksa koneksi, lalu coba lagi.',
        kind: ApiErrorKind.noAnswer,
      );
    } on http.ClientException {
      throw const ApiException(
        'Tidak dapat terhubung ke server. Periksa koneksi, lalu coba lagi.',
        kind: ApiErrorKind.noAnswer,
      );
    }
  }

  /// The JSON of a successful answer; every other answer throws.
  static Object? _decode(http.Response response) {
    final status = response.statusCode;
    if (status == 401) throw const ApiException.signedOut();
    // May come from the web server in front of the API, without JSON.
    if (status == 413) {
      throw const ApiException(
        'Ukuran file terlalu besar untuk server.',
        kind: ApiErrorKind.refused,
      );
    }

    Object? payload;
    var isJson = true;
    try {
      payload = jsonDecode(response.body);
    } on FormatException {
      isJson = false;
    }
    if (status >= 500) {
      throw ApiException(
        'Server sedang bermasalah. Coba lagi nanti.',
        kind: ApiErrorKind.noAnswer,
        serverDetail: _detail(payload),
      );
    }
    // Unknown addresses answer with a redirect to the website, not JSON.
    if (!isJson) {
      throw const ApiException(
        'Layanan ini belum tersedia di server.',
        kind: ApiErrorKind.noAnswer,
      );
    }
    if (status < 200 || status >= 300) {
      throw ApiException(
        _message(payload) ?? 'Permintaan ditolak server ($status).',
        kind: ApiErrorKind.refused,
      );
    }
    return payload;
  }

  Future<String> _readToken() async {
    try {
      final session = await _sessionStore.readSession();
      if (session != null) return session.token;
    } on Exception {
      // Unreadable session: the user has to sign in again.
    }
    throw const ApiException.signedOut();
  }

  static String? _detail(Object? payload) {
    if (payload case {'error_detail': final String detail}) return detail;
    return _message(payload);
  }

  static String? _message(Object? payload) {
    if (payload is! Map<String, dynamic>) return null;
    final message = payload['message'];
    if (message is String && message.trim().isNotEmpty) return message;
    final errors = payload['errors'];
    if (errors is Map<String, dynamic>) {
      for (final value in errors.values) {
        if (value is List && value.isNotEmpty && value.first is String) {
          return value.first as String;
        }
      }
    }
    return null;
  }
}

/// A file to upload, from memory ([bytes]) or from the device ([path]).
class ApiFile {
  final String field;
  final String name;
  final Uint8List? bytes;
  final String? path;

  const ApiFile({
    required this.field,
    required this.name,
    this.bytes,
    this.path,
  }) : assert(bytes != null || path != null);
}

enum ApiErrorKind {
  /// No usable answer (offline, timeout, server error). A sent change may or
  /// may not have been saved.
  noAnswer,

  /// The server refused the request; nothing was saved.
  refused,

  /// The session ended; the user has to sign in again.
  signedOut,
}

class ApiException implements Exception {
  final String message;
  final ApiErrorKind kind;

  /// Cause of a server error (5xx). May be technical: not for display unless
  /// the caller recognises it.
  final String? serverDetail;

  const ApiException(this.message, {required this.kind, this.serverDetail});

  const ApiException.signedOut()
    : message = 'Sesi Anda sudah berakhir. Silakan login ulang.',
      kind = ApiErrorKind.signedOut,
      serverDetail = null;

  /// The answer has an unexpected shape. A sent change may have been saved.
  const ApiException.unreadable()
    : message = 'Jawaban server tidak dapat dibaca. Coba lagi nanti.',
      kind = ApiErrorKind.noAnswer,
      serverDetail = null;

  @override
  String toString() => message;
}
