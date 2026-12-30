import 'package:flutter/foundation.dart';

import 'auth_controller.dart';
import 'fridge_api.dart';
import 'personal_api_client.dart';
import 'shopping_api.dart';
import 'cooking_api.dart';
import 'cooking_attempt_store.dart';
import 'cooking_controller.dart';

class InventoryChanges extends ChangeNotifier {
  int stockRevision = 0;
  int shoppingRevision = 0;
  void stockChanged() {
    stockRevision++;
    notifyListeners();
  }

  void shoppingChanged() {
    shoppingRevision++;
    notifyListeners();
  }

  void purchaseConfirmed() {
    stockRevision++;
    shoppingRevision++;
    notifyListeners();
  }
}

class PersonalServices {
  PersonalServices(this.auth, {CookingAttemptStore? cookingStore})
    : _cookingStore = cookingStore ?? const SecureCookingAttemptStore() {
    _userId = auth.user?.userId;
    auth.addListener(_sessionChanged);
  }
  final AuthController auth;
  final CookingAttemptStore _cookingStore;
  final _cooking = <String, CookingController>{};
  String? _userId;
  bool _disposed = false;
  final changes = InventoryChanges();
  late final client = PersonalApiClient(auth: auth);
  late final fridge = FridgeApi(client, onChanged: changes.stockChanged);
  late final shopping = ShoppingApi(
    client,
    onChanged: changes.shoppingChanged,
    onBought: changes.purchaseConfirmed,
  );
  CookingController cookingFor(String recipeId) {
    final userId = auth.user?.userId;
    if (userId == null) throw StateError('Vui lòng đăng nhập để xác nhận nấu.');
    final id = recipeId.trim();
    return _cooking.putIfAbsent(id, () {
      bool current() => !_disposed && auth.user?.userId == userId;
      final api = CookingApi(
        client,
        onConfirmed: () {
          if (current()) changes.stockChanged();
        },
      );
      return CookingController(
        userId: userId,
        recipeId: id,
        store: _cookingStore,
        isCurrentSession: current,
        send: (requestId) => api.confirm(id, requestId),
      );
    });
  }

  void _sessionChanged() {
    final userId = auth.user?.userId;
    if (_userId == userId) return;
    _userId = userId;
    for (final controller in _cooking.values) {
      controller.dispose();
    }
    _cooking.clear();
  }

  void dispose() {
    _disposed = true;
    auth.removeListener(_sessionChanged);
    for (final controller in _cooking.values) {
      controller.dispose();
    }
    _cooking.clear();
    changes.dispose();
  }
}
