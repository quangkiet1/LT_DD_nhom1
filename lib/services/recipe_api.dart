import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

class RecipeApi {
  static const _baseUrl = String.fromEnvironment('API_BASE_URL');
  static const _timeout = Duration(seconds: 10);

  Future<List<Map<String, dynamic>>> getRecipes() async {
    if (_baseUrl.trim().isEmpty) {
      throw StateError(
        'Thiếu API_BASE_URL. Chạy app với --dart-define=API_BASE_URL=<URL gốc '
        'của API đã mở được trên điện thoại>.',
      );
    }

    final baseUri = Uri.tryParse(_baseUrl.trim());
    if (baseUri == null ||
        !baseUri.hasAuthority ||
        baseUri.host.isEmpty ||
        (baseUri.scheme != 'http' && baseUri.scheme != 'https')) {
      throw ArgumentError.value(
        _baseUrl,
        'API_BASE_URL',
        'Phải là URL đầy đủ bắt đầu bằng http:// hoặc https://.',
      );
    }

    final uri = baseUri.resolve('/api/recipes');
    final client = http.Client();
    try {
      final response = await client
          .get(uri)
          .timeout(
            _timeout,
            onTimeout: () => throw TimeoutException(
              'GET $uri quá thời gian chờ 10 giây.',
              _timeout,
            ),
          );

      if (response.statusCode != 200) {
        throw Exception('GET $uri thất bại: HTTP ${response.statusCode}.');
      }

      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! List) {
        throw const FormatException(
          'API công thức phải trả về một JSON array.',
        );
      }

      return [
        for (final item in decoded)
          if (item is Map<String, dynamic>)
            item
          else
            throw const FormatException(
              'Mỗi công thức trong JSON array phải là một object.',
            ),
      ];
    } finally {
      client.close();
    }
  }
}
