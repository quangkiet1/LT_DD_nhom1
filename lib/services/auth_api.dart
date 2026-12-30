import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/auth_user.dart';
import 'api_config.dart';

class AuthException implements Exception {
  const AuthException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;
  @override
  String toString() => message;
}

class AuthApi {
  Future<AuthUser> register({
    required String displayName,
    required String email,
    required String password,
  }) async {
    final json = await _request(
      'POST',
      '/api/auth/register',
      expectedStatus: 201,
      body: {
        'displayName': displayName.trim(),
        'email': email.trim(),
        'password': password,
      },
    );
    return AuthUser.fromJson(json);
  }

  Future<AuthLoginResponse> login({
    required String email,
    required String password,
  }) async {
    final json = await _request(
      'POST',
      '/api/auth/login',
      body: {'email': email.trim(), 'password': password},
    );
    return AuthLoginResponse.fromJson(json);
  }

  Future<AuthUser> me(String token) async =>
      AuthUser.fromJson(await _request('GET', '/api/auth/me', token: token));

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, String>? body,
    String? token,
    int expectedStatus = 200,
  }) async {
    final request = http.Request(method, ApiConfig.uri(path))
      ..followRedirects = false
      ..headers['Accept'] = 'application/json';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json; charset=utf-8';
      request.body = jsonEncode(body);
    }
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    final client = http.Client();
    try {
      final response = await client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(ApiConfig.timeout);
      if (response.statusCode != expectedStatus) {
        final message = switch (response.statusCode) {
          409 => 'Email đã được sử dụng.',
          401 when path.endsWith('/login') => 'Email hoặc mật khẩu không đúng.',
          401 => 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.',
          400 =>
            'Thông tin không hợp lệ. Vui lòng kiểm tra email, tên và mật khẩu.',
          >= 300 && < 400 =>
            'API đang chuyển hướng. Vui lòng kiểm tra API_BASE_URL.',
          _ => 'Dịch vụ xác thực tạm thời không khả dụng. Vui lòng thử lại.',
        };
        throw AuthException(message, statusCode: response.statusCode);
      }
      try {
        final json = jsonDecode(utf8.decode(response.bodyBytes));
        if (json is Map<String, dynamic>) return json;
      } on FormatException {
        // Do not include response bodies: a login response can contain a token.
      }
      throw const FormatException(
        'Phản hồi xác thực không phải JSON object hợp lệ.',
      );
    } on TimeoutException {
      throw const AuthException(
        'Kết nối quá thời gian chờ 10 giây. Vui lòng thử lại.',
      );
    } on http.ClientException {
      throw const AuthException(
        'Không kết nối được máy chủ. Kiểm tra mạng rồi thử lại.',
      );
    } finally {
      client.close();
    }
  }
}
