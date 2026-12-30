class ShoppingItem {
  const ShoppingItem({
    required this.ingredientId,
    required this.name,
    required this.unit,
    required this.quantity,
  });
  final String ingredientId;
  final String name;
  final String unit;
  final double quantity;
  factory ShoppingItem.fromJson(Map<String, dynamic> json) => ShoppingItem(
    ingredientId: json['ingredientId'] as String,
    name: json['name'] as String,
    unit: json['unit'] as String,
    quantity: (json['quantity'] as num).toDouble(),
  );
}

class BoughtReceipt {
  const BoughtReceipt({
    required this.ingredientId,
    required this.purchasedQuantity,
    required this.availableQuantity,
    required this.shoppingItemRemoved,
  });
  final String ingredientId;
  final num purchasedQuantity;
  final num availableQuantity;
  final bool shoppingItemRemoved;
  factory BoughtReceipt.fromJson(Map<String, dynamic> json) => BoughtReceipt(
    ingredientId: json['ingredientId'] as String,
    purchasedQuantity: json['purchasedQuantity'] as num,
    availableQuantity: json['availableQuantity'] as num,
    shoppingItemRemoved: json['shoppingItemRemoved'] as bool,
  );
}
