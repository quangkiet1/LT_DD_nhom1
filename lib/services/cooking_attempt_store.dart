import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/cooking.dart';
import 'api_config.dart';

abstract interface class CookingAttemptStore {
  Future<CookingAttempt?> read(String userId, String recipeId);
  Future<void> save(String userId, String recipeId, CookingAttempt attempt);
}

class SecureCookingAttemptStore implements CookingAttemptStore {
  const SecureCookingAttemptStore();
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(resetOnError: false),
  );
  // Bind retries to the same API, account and recipe across app restarts.
  String _key(String userId, String recipeId) =>
      'bep_co_san.cooking.${Uri.encodeComponent(ApiConfig.baseUrl)}.${Uri.encodeComponent(userId)}.${Uri.encodeComponent(recipeId.trim())}';
  @override
  Future<CookingAttempt?> read(String userId, String recipeId) async {
    final value = await _storage.read(key: _key(userId, recipeId));
    if (value == null) return null;
    return CookingAttempt.fromJson(jsonDecode(value) as Map<String, dynamic>);
  }

  @override
  Future<void> save(String userId, String recipeId, CookingAttempt attempt) =>
      _storage.write(
        key: _key(userId, recipeId),
        value: jsonEncode(attempt.toJson()),
      );
}
