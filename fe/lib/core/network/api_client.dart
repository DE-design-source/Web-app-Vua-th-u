import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:buildmap/core/network/api_exception.dart';
import 'package:http/http.dart' as http;

class UploadFile {
  const UploadFile({required this.name, required this.bytes});

  final String name;
  final Uint8List bytes;
}

/// Kết quả thành công: [data] là phần `data` của phong bì.
class ApiResult {
  const ApiResult(this.data, {this.total = 0});

  final Object? data;
  final int total;

  Map<String, dynamic> get map {
    final value = data;
    if (value is Map<String, dynamic>) return value;
    throw const ApiException.badData();
  }

  List<Map<String, dynamic>> get list {
    final value = data;
    if (value is! List) throw const ApiException.badData();
    return value.whereType<Map<String, dynamic>>().toList();
  }
}

class ApiClient {
  ApiClient({required this.baseUrl, http.Client? client})
    : _client = client ?? http.Client();

  static const Duration _timeout = Duration(seconds: 20);

  /// Giờ chờ tải lên theo dung lượng: ít nhất 3 phút, cộng thêm theo tốc độ mạng yếu
  /// (khoảng 64 KB/s, 3G chập chờn), tối đa 20 phút.
  static Duration uploadTimeout(int bytes) {
    const min = Duration(minutes: 3);
    const max = Duration(minutes: 20);
    final scaled = Duration(seconds: 60 + bytes ~/ (64 * 1024));
    return scaled < min ? min : (scaled > max ? max : scaled);
  }

  final String baseUrl;
  final http.Client _client;

  String? token;

  /// "thamdinh" khi đăng nhập bằng ô Thẩm định viên (gửi `X-App-Role`); ô Cộng tác viên: null,
  /// máy chủ coi là CTV, không có mục Thẩm định (góp ý 18/12/2026).
  String? appRole;

  /// Gọi khi máy chủ báo phiên hết hạn (401) trong lúc đang đăng nhập.
  void Function()? onUnauthorized;

  Map<String, String> get authHeaders => {
    if (token != null) 'Authorization': 'Bearer $token',
    if (token != null && appRole != null) 'X-App-Role': appRole!,
  };

  Uri uri(String path, [Map<String, String> query = const {}]) =>
      Uri.parse('$baseUrl/api/v1$path')
          .replace(queryParameters: query.isEmpty ? null : query);

  Future<ApiResult> get(String path, {Map<String, String> query = const {}}) =>
      _send(http.Request('GET', uri(path, query)), _timeout);

  Future<ApiResult> post(String path, [Map<String, Object?>? body]) =>
      _json('POST', path, body);

  Future<ApiResult> put(String path, Map<String, Object?> body) =>
      _json('PUT', path, body);

  Future<ApiResult> delete(String path) => _json('DELETE', path, null);

  /// [field] là tên phần chứa file (`files`; logo nhà thầu dùng `file`).
  Future<ApiResult> upload(
    String path,
    List<UploadFile> files, {
    Map<String, String> fields = const {},
    String field = 'files',
  }) {
    final request = http.MultipartRequest('POST', uri(path))
      ..fields.addAll(fields)
      ..files.addAll(
        files.map(
          (f) => http.MultipartFile.fromBytes(field, f.bytes, filename: f.name),
        ),
      );
    final bytes = files.fold<int>(0, (sum, f) => sum + f.bytes.length);
    return _send(request, uploadTimeout(bytes));
  }

  /// Gửi thẳng nội dung thô (vd ghi âm) với [contentType], đọc phong bì như thường.
  Future<ApiResult> postBytes(
    String path,
    Uint8List bytes,
    String contentType, {
    Duration timeout = const Duration(minutes: 2),
  }) {
    final request = http.Request('POST', uri(path))
      ..headers['Content-Type'] = contentType
      ..bodyBytes = bytes;
    return _send(request, timeout);
  }

  /// Nội dung thô (ảnh, logo), không có phong bì.
  Future<Uint8List> getBytes(String path) async =>
      (await _raw(http.Request('GET', uri(path)), _timeout)).bodyBytes;

  /// JSON không có phong bì (vd `/geo/divisions` trả thẳng mảng).
  Future<Object?> getJson(String path) async =>
      _decode(await _raw(http.Request('GET', uri(path)), _timeout));

  Future<ApiResult> _json(
    String method,
    String path,
    Map<String, Object?>? body,
  ) {
    final request = http.Request(method, uri(path));
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    return _send(request, _timeout);
  }

  Future<ApiResult> _send(http.BaseRequest request, Duration timeout) async =>
      _parse(await _raw(request, timeout));

  Future<http.Response> _raw(http.BaseRequest request, Duration timeout) async {
    request.headers.addAll(authHeaders);
    final sentToken = token;
    final http.Response response;
    try {
      response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(timeout);
    } on TimeoutException {
      throw const ApiException.timeout();
    } on http.ClientException {
      throw const ApiException.network();
    } on Exception {
      throw const ApiException.network();
    }
    if (response.statusCode < 300) return response;
    final error = _error(response);
    if (error.isUnauthorized && sentToken != null && sentToken == token) {
      onUnauthorized?.call();
    }
    throw error;
  }

  /// Phong bì của máy chủ: {"success": true, "data": ...}.
  ApiResult _parse(http.Response response) {
    if (response.bodyBytes.isEmpty) return const ApiResult(null);
    final body = _decode(response);
    if (body is! Map<String, dynamic>) throw const ApiException.badData();
    if (body['success'] == false) throw _error(response);
    return ApiResult(body['data']);
  }

  ApiException _error(http.Response response) {
    Object? body;
    try {
      body = _decode(response);
    } on ApiException {
      body = null;
    }
    // Lỗi: {"success": false, "error": "câu báo tiếng Việt"}, không có mã lỗi riêng.
    if (body case {'error': final String message} when message.isNotEmpty) {
      return ApiException(
        message,
        code: _codes[response.statusCode] ?? 'unknown',
        status: response.statusCode,
      );
    }
    return ApiException(
      'Máy chủ gặp lỗi (${response.statusCode}), thử lại sau.',
      status: response.statusCode,
    );
  }

  static const Map<int, String> _codes = {
    400: 'invalid',
    401: 'unauthorized',
    403: 'forbidden',
    404: 'not_found',
    409: 'conflict',
    429: 'too_many_requests',
    503: 'unavailable',
  };

  Object? _decode(http.Response response) {
    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw const ApiException.badData();
    }
  }
}
