import '../models/fridge.dart';

/// Product-facing boundary. HTTP implementation follows the supplied N1-5 contract.
abstract interface class FridgeRepository {
  Future<List<FridgeItem>> loadItems();
  Future<List<FridgeIngredient>> loadCatalog();
  Future<void> addItem(FridgeItemDraft draft);
  Future<void> updateItem(String itemId, FridgeItemDraft draft);
  Future<void> deleteItem(String itemId);
  Future<RecipeStockCheck> checkRecipeIngredients(String recipeId);
}
