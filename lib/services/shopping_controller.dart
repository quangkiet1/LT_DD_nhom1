import 'package:flutter/foundation.dart';

import '../models/shopping.dart';
import 'personal_api_client.dart';
import 'shopping_api.dart';

enum ShoppingPhase { loading, ready, error }

class ShoppingController extends ChangeNotifier {
  ShoppingController({required this.repository});
  final ShoppingRepository repository;
  ShoppingPhase phase = ShoppingPhase.loading;
  List<ShoppingItem> items = const [];
  String? error;
  String? actionError;
  bool saving = false;
  bool _disposed = false;
  int _version = 0;
  void _emit() {
    if (!_disposed) notifyListeners();
  }

  Future<void> load() async {
    if (_disposed) return;
    final version = ++_version;
    phase = ShoppingPhase.loading;
    error = null;
    _emit();
    try {
      final rows = await repository.loadItems();
      if (_disposed || version != _version) return;
      items = List.unmodifiable(rows);
      phase = ShoppingPhase.ready;
    } catch (e) {
      if (_disposed || version != _version) return;
      phase = ShoppingPhase.error;
      error = e is PersonalApiException
          ? e.message
          : 'Chưa tải được danh sách đi chợ.';
    }
    _emit();
  }

  Future<T?> _write<T>(Future<T> Function() action) async {
    if (saving || _disposed) return null;
    saving = true;
    actionError = null;
    _emit();
    try {
      final result = await action();
      if (_disposed) return null;
      await load();
      return _disposed ? null : result;
    } catch (e) {
      if (!_disposed) actionError = e is PersonalApiException ? e.message : 'Chưa xác nhận thao tác thành công. Tải lại danh sách rồi thử lại.';
      return null;
    } finally {
      saving = false;
      _emit();
    }
  }

  Future<bool> update(String id, num quantity) async =>
      await _write(() async {
        await repository.updateQuantity(id, quantity);
        return true;
      }) ??
      false;
  Future<bool> remove(String id) async =>
      await _write(() async {
        await repository.remove(id);
        return true;
      }) ??
      false;
  Future<BoughtReceipt?> bought(String id, num quantity) =>
      _write(() => repository.markBought(id, quantity));
  @override
  void dispose() {
    _disposed = true;
    _version++;
    super.dispose();
  }
}
