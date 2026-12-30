import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_config.dart';
import 'auth_api.dart';
import 'auth_controller.dart';

class PersonalApiException implements Exception {
  const PersonalApiException(
    this.message, {
    this.statusCode,
    this.code,
    this.data,
  });
  final String message;
  final int? statusCode;
  final String? code;
  final Map<String, dynamic>? data;
  @override
  String toString() => message;
}

class PersonalApiClient {
  PersonalApiClient({required this.auth});
  final AuthController auth;
  // Server inventory locking can wait 15 seconds before returning inventory_busy.
  static const timeout = Duration(seconds: 25);
  static String segment(String id) => Uri.encodeComponent(id.trim());

  Future<http.Response> request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Set<int> success = const {200},
    bool public = false,
  }) => public
      ? _send(method, path, body, success, null)
      : auth.withToken((token) => _send(method, path, body, success, token));

  Future<http.Response> _send(
    String method,
    String path,
    Map<String, dynamic>? body,
    Set<int> success,
    String? token,
  ) async {
    final request = http.Request(method, ApiConfig.uri(path))
      ..followRedirects = false
      ..headers['Accept'] = 'application/json';
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json; charset=utf-8';
      request.body = jsonEncode(body);
    }
    final client = http.Client();
    try {
      final response = await client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(timeout);
      if (response.statusCode == 401) {
        throw const AuthException(
          'Phiên đã hết hạn. Vui lòng đăng nhập lại.',
          statusCode: 401,
        );
      }
      if (!success.contains(response.statusCode)) {
        Map<String, dynamic>? data;
        try {
          data = object(response);
        } on FormatException {
          /* Empty errors are allowed. */
        }
        final message =
            data?['message'] as String? ??
            data?['title'] as String? ??
            switch (response.statusCode) {
              404 => 'Không tìm thấy dữ liệu hoặc mục không thuộc tài khoản hiện tại.',
              409 =>
                'Dữ liệu đã thay đổi hoặc mục đã tồn tại. Vui lòng tải lại.',
              503 => 'Tồn kho đang được cập nhật. Vui lòng thử lại.',
              400 => 'Thông tin gửi lên không hợp lệ. Vui lòng kiểm tra lại.',
              _ => 'Không hoàn tất được yêu cầu (HTTP ${response.statusCode}).',
            };
        throw PersonalApiException(
          message,
          statusCode: response.statusCode,
          code: data?['code'] as String?,
          data: data,
        );
      }
      return response;
    } on TimeoutException {
      throw const PersonalApiException(
        'Chưa nhận được xác nhận từ máy chủ. Kiểm tra kết nối rồi thử lại.',
      );
    } on http.ClientException {
      throw const PersonalApiException(
        'Không kết nối được máy chủ. Kiểm tra mạng rồi thử lại.',
      );
    } finally {
      client.close();
    }
  }

  static Map<String, dynamic> object(http.Response response) {
    try {
      final value = jsonDecode(utf8.decode(response.bodyBytes));
      if (value is Map<String, dynamic>) return value;
    } on FormatException {
      /* Never expose response bodies in errors. */
    }
    throw const FormatException(
      'Dữ liệu máy chủ không phải JSON object hợp lệ.',
    );
  }

  static List<Map<String, dynamic>> rows(http.Response response) {
    try {
      final value = jsonDecode(utf8.decode(response.bodyBytes));
      if (value is List && value.every((e) => e is Map<String, dynamic>)) {
        return value.cast<Map<String, dynamic>>();
      }
    } on FormatException {
      /* Never expose response bodies in errors. */
    }
    throw const FormatException('Dữ liệu máy chủ không phải danh sách hợp lệ.');
  }
}
