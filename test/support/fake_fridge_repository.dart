import 'dart:async';

import 'package:bep_co_san/models/fridge.dart';
import 'package:bep_co_san/services/fridge_repository.dart';

// UI fixtures only. No production adapter or API response is simulated in-app.
class FakeFridgeRepository implements FridgeRepository {
  List<FridgeItem> items = [];
  List<FridgeIngredient> catalog = [];
  RecipeStockCheck checkResult = const RecipeStockCheck(
    recipeId: 'test',
    hasIngredientData: false,
    isEnough: false,
    ingredients: [],
  );
  int loads = 0;
  int writes = 0;
  int checks = 0;
  int catalogLoads = 0;
  bool failLoad = false;
  bool failWrite = false;
  bool failCatalog = false;
  bool failCheck = false;
  Completer<void>? writeCompletion;
  FridgeItemDraft? lastDraft;
  String? lastItemId;
  String? checkedRecipeId;

  @override
  Future<List<FridgeItem>> loadItems() async {
    loads++;
    if (failLoad) throw StateError('Read failed');
    return items;
  }

  @override
  Future<List<FridgeIngredient>> loadCatalog() async {
    catalogLoads++;
    if (failCatalog) throw StateError('Catalog failed');
    return catalog;
  }

  Future<void> _write() async {
    writes++;
    if (writeCompletion != null) await writeCompletion!.future;
    if (failWrite) throw StateError('Write failed');
  }

  @override
  Future<void> addItem(FridgeItemDraft draft) async {
    lastDraft = draft;
    await _write();
  }

  @override
  Future<void> updateItem(String itemId, FridgeItemDraft draft) async {
    lastItemId = itemId;
    lastDraft = draft;
    await _write();
  }

  @override
  Future<void> deleteItem(String itemId) async {
    lastItemId = itemId;
    await _write();
  }

  @override
  Future<RecipeStockCheck> checkRecipeIngredients(String recipeId) async {
    checks++;
    checkedRecipeId = recipeId;
    if (failCheck) throw StateError('Check failed');
    return checkResult;
  }
}
