import '../models/fridge.dart';
import 'fridge_repository.dart';
import 'personal_api_client.dart';

class FridgeApi implements FridgeRepository {
  FridgeApi(this.client, {this.onChanged});
  final PersonalApiClient client;
  final void Function()? onChanged;

  @override
  Future<List<FridgeItem>> loadItems() async =>
      PersonalApiClient.rows(await client.request('GET', '/api/fridge'))
          .map(FridgeItem.fromJson)
          .toList();
  @override
  Future<List<FridgeIngredient>> loadCatalog() async => PersonalApiClient.rows(
    await client.request('GET', '/api/ingredients', public: true),
  ).map(FridgeIngredient.fromJson).toList();
  @override
  Future<void> addItem(FridgeItemDraft draft) async {
    _validate(draft.quantity);
    await client.request(
      'POST',
      '/api/fridge',
      body: draft.toJson(),
      success: const {201},
    );
    onChanged?.call();
  }

  @override
  Future<void> updateItem(String itemId, FridgeItemDraft draft) async {
    _validate(draft.quantity);
    await client.request(
      'PUT',
      '/api/fridge/${PersonalApiClient.segment(itemId)}',
      body: draft.toJson(includeIngredient: false),
      success: const {204},
    );
    onChanged?.call();
  }

  @override
  Future<void> deleteItem(String itemId) async {
    await client.request(
      'DELETE',
      '/api/fridge/${PersonalApiClient.segment(itemId)}',
      success: const {204},
    );
    onChanged?.call();
  }

  @override
  Future<RecipeStockCheck> checkRecipeIngredients(String recipeId) async {
    final response = await client.request(
      'GET',
      '/api/recipes/${PersonalApiClient.segment(recipeId)}/check',
      success: const {200, 409},
    );
    return RecipeStockCheck.fromJson(PersonalApiClient.object(response));
  }

  void _validate(num quantity) {
    if (parseInventoryQuantity(quantity.toString()) == null) {
      throw const PersonalApiException(
        'Số lượng phải lớn hơn 0, không quá 99999999.99 và tối đa 2 số lẻ.',
      );
    }
  }
}
