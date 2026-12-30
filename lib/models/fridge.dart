// N1-5 mappings follow the backend contract received on 2026-12-30.
class FridgeIngredient {
  const FridgeIngredient({
    required this.id,
    required this.name,
    required this.unit,
  });
  final String id;
  final String name;
  final String unit;

  factory FridgeIngredient.fromJson(Map<String, dynamic> json) =>
      FridgeIngredient(
        id: json['ingredientId'] as String,
        name: json['name'] as String,
        unit: json['unit'] as String,
      );
}

class FridgeItem {
  const FridgeItem({
    required this.id,
    required this.ingredientId,
    required this.name,
    required this.quantity,
    required this.unit,
    this.expiresOn,
  });
  final String id;
  final String ingredientId;
  final String name;
  final double quantity;
  final String unit;
  final DateTime? expiresOn;

  factory FridgeItem.fromJson(Map<String, dynamic> json) => FridgeItem(
    id: json['ingredientId'] as String,
    ingredientId: json['ingredientId'] as String,
    name: json['name'] as String,
    quantity: (json['quantity'] as num).toDouble(),
    unit: json['unit'] as String,
    expiresOn: json['nearestExpiryDate'] == null
        ? null
        : DateTime.parse(json['nearestExpiryDate'] as String),
  );
}

class FridgeItemDraft {
  const FridgeItemDraft({
    required this.ingredientId,
    required this.quantity,
    this.expiresOn,
  });
  final String ingredientId;
  final double quantity;
  final DateTime? expiresOn;

  Map<String, dynamic> toJson({bool includeIngredient = true}) => {
    if (includeIngredient) 'ingredientId': ingredientId.trim(),
    'quantity': quantity,
    'nearestExpiryDate': expiresOn == null ? null : formatApiDate(expiresOn!),
  };
}

class IngredientAvailability {
  const IngredientAvailability({
    required this.ingredientId,
    required this.name,
    required this.unit,
    required this.requiredQuantity,
    required this.availableQuantity,
    required this.missingQuantity,
    required this.isEnough,
  });
  final String ingredientId;
  final String name;
  final String unit;
  // Values must come from the service. The UI performs no stock/unit arithmetic.
  final num requiredQuantity;
  final num availableQuantity;
  final num missingQuantity;
  final bool isEnough;

  factory IngredientAvailability.fromJson(Map<String, dynamic> json) =>
      IngredientAvailability(
        ingredientId: json['ingredientId'] as String,
        name: json['name'] as String,
        unit: json['unit'] as String,
        requiredQuantity: json['requiredQuantity'] as num,
        availableQuantity: json['availableQuantity'] as num,
        missingQuantity: json['missingQuantity'] as num,
        isEnough: json['isEnough'] as bool,
      );
}

class RecipeStockCheck {
  const RecipeStockCheck({
    required this.recipeId,
    required this.hasIngredientData,
    required this.isEnough,
    required this.ingredients,
    this.code,
    this.message,
  });
  final String recipeId;
  final bool hasIngredientData;
  final bool isEnough;
  final List<IngredientAvailability> ingredients;
  final String? code;
  final String? message;

  factory RecipeStockCheck.fromJson(Map<String, dynamic> json) =>
      RecipeStockCheck(
        recipeId: json['recipeId'] as String,
        hasIngredientData: json['hasIngredientData'] as bool,
        isEnough: json['isEnough'] as bool,
        ingredients: (json['ingredients'] as List)
            .map(
              (e) => IngredientAvailability.fromJson(e as Map<String, dynamic>),
            )
            .toList(),
        code: json['code'] as String?,
        message: json['message'] as String?,
      );
}

double? parseInventoryQuantity(String input) {
  final value = input.trim().replaceAll(',', '.');
  if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(value)) return null;
  final quantity = double.tryParse(value);
  return quantity == null ||
          !quantity.isFinite ||
          quantity <= 0 ||
          quantity > 99999999.99
      ? null
      : quantity;
}

String formatApiDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

String formatFridgeQuantity(num value) {
  final text = value.toString();
  return text.endsWith('.0') ? text.substring(0, text.length - 2) : text;
}
