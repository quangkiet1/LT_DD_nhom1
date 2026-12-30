import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_config.dart';

class RecipeApi {
  static const _timeout = ApiConfig.timeout;

  Future<List<Map<String, dynamic>>> getRecipes() async {
    final response = await _get('/api/recipes');
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! List) {
      throw const FormatException('API công thức phải trả về một JSON array.');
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
  }

  /// Returns null only when the API reports that the recipe does not exist.
  Future<Map<String, dynamic>?> getRecipeById(String recipeId) async {
    if (recipeId.trim().isEmpty) {
      throw ArgumentError.value(recipeId, 'recipeId', 'Không được để trống.');
    }
    final response = await _get(
      '/api/recipes/${Uri.encodeComponent(recipeId)}',
      allowNotFound: true,
    );
    if (response.statusCode == 404) return null;

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException(
        'Chi tiết công thức phải là một JSON object.',
      );
    }
    return decoded;
  }

  Future<http.Response> _get(String path, {bool allowNotFound = false}) async {
    final uri = ApiConfig.uri(path);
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

      if (response.statusCode != 200 &&
          !(allowNotFound && response.statusCode == 404)) {
        throw Exception('GET $uri thất bại: HTTP ${response.statusCode}.');
      }
      return response;
    } finally {
      client.close();
    }
  }
}
