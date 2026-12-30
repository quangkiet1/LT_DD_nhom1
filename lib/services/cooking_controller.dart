import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../models/cooking.dart';
import '../models/fridge.dart';
import 'auth_api.dart';
import 'cooking_attempt_store.dart';
import 'personal_api_client.dart';

class CookingController extends ChangeNotifier {
  CookingController({
    required this.userId,
    required String recipeId,
    required this.store,
    required this.send,
    required this.isCurrentSession,
    String Function()? newRequestId,
  }) : recipeId = recipeId.trim(),
       _newRequestId = newRequestId ?? const Uuid().v4;
  final String userId;
  final String recipeId;
  final CookingAttemptStore store;
  final Future<CookingReceipt> Function(String requestId) send;
  final bool Function() isCurrentSession;
  final String Function() _newRequestId;
  CookingAttempt? _attempt;
  bool loading = false;
  bool sending = false;
  bool loaded = false;
  bool _disposed = false;
  String? error;
  String? errorCode;
  String? warning;
  RecipeStockCheck? check;
  CookingReceipt? get receipt => _attempt?.receipt;
  bool get hasPending => _attempt != null && receipt == null;
  bool get canStartNew =>
      (receipt != null && warning == null) ||
      errorCode == 'request_id_conflict';
  void _emit() {
    if (!_disposed) notifyListeners();
  }

  Future<void> load() async {
    if (_disposed || sending || loading) return;
    loading = true;
    loaded = false;
    error = null;
    _emit();
    try {
      final attempt = await store.read(userId, recipeId);
      if (attempt?.receipt != null && attempt!.receipt!.recipeId != recipeId) {
        throw const FormatException('Lần nấu đã lưu không khớp công thức.');
      }
      _attempt = attempt;
      loaded = true;
    } catch (_) {
      error = 'Không đọc được lần xác nhận đã lưu. Hãy thử lại để tránh trừ tồn hai lần.';
    } finally {
      loading = false;
      _emit();
    }
  }

  Future<void> retrySaveReceipt() async {
    if (_disposed || sending || receipt == null || !isCurrentSession()) return;
    sending = true;
    _emit();
    try {
      await store.save(userId, recipeId, _attempt!);
      warning = null;
    } catch (_) {
      warning = 'Chưa lưu được kết quả trên máy. Hãy thử lưu lại trước khi xác nhận lần nấu mới.';
    } finally {
      sending = false;
      _emit();
    }
  }

  /// Called only after explicit confirmation in the UI; never from load/build.
  Future<void> confirm({bool newAttempt = false}) async {
    if (_disposed || !loaded || loading || sending || !isCurrentSession()) {
      return;
    }
    if (newAttempt && !canStartNew) return;
    if (!newAttempt && receipt != null) return;
    sending = true;
    error = null;
    errorCode = null;
    warning = null;
    check = null;
    _emit();
    try {
      if (_attempt == null || newAttempt) {
        final pending = CookingAttempt(requestId: _newRequestId());
        // If this write fails, no HTTP request may be sent.
        try {
          await store.save(userId, recipeId, pending);
        } catch (_) {
          error = 'Chưa lưu được mã xác nhận an toàn. Chưa gửi yêu cầu nấu; hãy thử lại.';
          return;
        }
        _attempt = pending;
      }
      if (!isCurrentSession() || _disposed) return;
      final acknowledged = await send(_attempt!.requestId);
      _attempt = CookingAttempt(
        requestId: acknowledged.requestId,
        receipt: acknowledged,
      );
      try {
        await store.save(userId, recipeId, _attempt!);
      } catch (_) {
        // The already durable pending ID can still be replayed safely on restart.
        warning = 'Máy chủ đã xác nhận nhưng chưa lưu được kết quả trên máy. Khi mở lại, hãy thử lại lần đang chờ; không tạo lần nấu mới.';
      }
    } on PersonalApiException catch (e) {
      error = e.message;
      errorCode = e.code;
      if (e.statusCode == 409 &&
          const {
            'insufficient_ingredients',
            'recipe_ingredients_missing',
            'recipe_ingredients_invalid',
          }.contains(e.code)) {
        final data = e.data?['check'];
        if (data is Map<String, dynamic>) {
          try {
            final value = RecipeStockCheck.fromJson(data);
            if (value.recipeId == recipeId) check = value;
          } catch (_) {
            /* Keep the business error if check data is malformed. */
          }
        }
      }
    } on AuthException catch (e) {
      error = e.message;
    } catch (_) {
      error = 'Chưa xác minh được kết quả từ máy chủ. Hãy thử lại cùng lần xác nhận.';
    } finally {
      sending = false;
      _emit();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
