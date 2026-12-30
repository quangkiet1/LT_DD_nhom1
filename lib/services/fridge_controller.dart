import 'package:flutter/foundation.dart';

import '../models/fridge.dart';
import 'fridge_repository.dart';
import 'personal_api_client.dart';

enum FridgePhase { notConnected, loading, ready, error }

class FridgeController extends ChangeNotifier {
  FridgeController({FridgeRepository? repository})
    : _repository = repository,
      _phase = repository == null
          ? FridgePhase.notConnected
          : FridgePhase.loading;

  final FridgeRepository? _repository;
  FridgePhase _phase;
  List<FridgeItem> _items = const [];
  bool _saving = false;
  bool _disposed = false;
  int _loadVersion = 0;
  String? _error;
  String? _actionError;

  FridgePhase get phase => _phase;
  List<FridgeItem> get items => _items;
  bool get connected => _repository != null;
  bool get saving => _saving;
  String? get error => _error;
  String? get actionError => _actionError;
  void _emit() {
    if (!_disposed) notifyListeners();
  }

  Future<void> load() async {
    final repository = _repository;
    if (_disposed || repository == null) return;
    final version = ++_loadVersion;
    _phase = FridgePhase.loading;
    _error = null;
    _emit();
    try {
      final rows = await repository.loadItems();
      if (_disposed || version != _loadVersion) return;
      _items = List.unmodifiable(rows);
      _phase = FridgePhase.ready;
    } catch (error) {
      if (_disposed || version != _loadVersion) return;
      _phase = FridgePhase.error;
      _error = error is PersonalApiException
          ? error.message
          : 'Chưa tải được tồn kho. Vui lòng thử lại.';
    }
    _emit();
  }

  Future<List<FridgeIngredient>> loadCatalog() async {
    final repository = _repository;
    if (repository == null) throw StateError('Danh mục chưa được kết nối.');
    return List.unmodifiable(await repository.loadCatalog());
  }

  /// True means the mutation was acknowledged. Refresh status is separate,
  /// so retrying a failed refresh does not submit a successful write twice.
  Future<bool> save(FridgeItemDraft draft, {String? itemId}) => _write(
    (repository) => itemId == null
        ? repository.addItem(draft)
        : repository.updateItem(itemId, draft),
    'Chưa xác nhận lưu thành công. Vui lòng kiểm tra kết nối rồi thử lại.',
  );

  Future<bool> remove(String itemId) => _write(
    (repository) => repository.deleteItem(itemId),
    'Chưa xác nhận xóa thành công. Vui lòng kiểm tra kết nối rồi thử lại.',
  );

  Future<bool> _write(
    Future<void> Function(FridgeRepository) operation,
    String failureMessage,
  ) async {
    final repository = _repository;
    if (_disposed || _saving || repository == null) return false;
    _saving = true;
    _actionError = null;
    _emit();
    try {
      await operation(repository);
      if (_disposed) return false;
      await load();
      return !_disposed;
    } catch (error) {
      if (!_disposed) {
        _actionError = error is PersonalApiException
            ? error.message
            : failureMessage;
      }
      return false;
    } finally {
      _saving = false;
      _emit();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _loadVersion++;
    super.dispose();
  }
}
