import '../models/fridge.dart';
import '../models/shopping.dart';
import 'personal_api_client.dart';

abstract interface class ShoppingRepository {
  Future<List<ShoppingItem>> loadItems();
  Future<void> addOrReplace(String ingredientId, num quantity);
  Future<void> updateQuantity(String ingredientId, num quantity);
  Future<void> remove(String ingredientId);
  Future<BoughtReceipt> markBought(String ingredientId, num quantity);
}

class ShoppingApi implements ShoppingRepository {
  ShoppingApi(this.client, {required this.onChanged, required this.onBought});
  final PersonalApiClient client;
  final void Function() onChanged;
  final void Function() onBought;
  String _path(String id) => '/api/shopping/${PersonalApiClient.segment(id)}';
  void _validate(num quantity) {
    if (parseInventoryQuantity(quantity.toString()) == null) {
      throw const PersonalApiException(
        'Số lượng phải lớn hơn 0, tối đa 99999999.99 và 2 số lẻ.',
      );
    }
  }

  @override
  Future<List<ShoppingItem>> loadItems() async =>
      PersonalApiClient.rows(await client.request('GET', '/api/shopping'))
          .map(ShoppingItem.fromJson)
          .toList();
  @override
  Future<void> addOrReplace(String ingredientId, num quantity) async {
    _validate(quantity);
    await client.request(
      'POST',
      '/api/shopping',
      body: {'ingredientId': ingredientId.trim(), 'quantity': quantity},
      success: const {200, 201},
    );
    onChanged();
  }

  @override
  Future<void> updateQuantity(String ingredientId, num quantity) async {
    _validate(quantity);
    await client.request(
      'PUT',
      _path(ingredientId),
      body: {'quantity': quantity},
      success: const {204},
    );
    onChanged();
  }

  @override
  Future<void> remove(String ingredientId) async {
    await client.request('DELETE', _path(ingredientId), success: const {204});
    onChanged();
  }

  @override
  Future<BoughtReceipt> markBought(String ingredientId, num quantity) async {
    _validate(quantity);
    final response = await client.request(
      'POST',
      '${_path(ingredientId)}/bought',
      body: {'quantity': quantity},
    );
    final receipt = BoughtReceipt.fromJson(PersonalApiClient.object(response));
    if (!receipt.shoppingItemRemoved ||
        receipt.ingredientId != ingredientId.trim()) {
      throw const FormatException(
        'Phản hồi xác nhận mua không hợp lệ. Hãy tải lại danh sách.',
      );
    }
    onBought();
    return receipt;
  }
}
