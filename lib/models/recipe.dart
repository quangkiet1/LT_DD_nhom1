class RecipeIngredient {
  const RecipeIngredient({
    required this.ingredientId,
    required this.quantity,
    this.name,
    this.unit,
  });

  final String ingredientId;
  final double quantity;
  final String? name;
  final String? unit;

  factory RecipeIngredient.fromJson(Map<String, dynamic> json) {
    return RecipeIngredient(
      ingredientId: json['ingredientId'] as String,
      name: json['name'] as String,
      quantity: (json['quantity'] as num).toDouble(),
      unit: json['unit'] as String,
    );
  }
}

class Recipe {
  const Recipe({
    required this.id,
    required this.name,
    required this.category,
    required this.cookTimeMinutes,
    required this.servings,
    required this.ingredients,
    required this.steps,
  });

  final String id;
  final String name;
  final String category;
  final int cookTimeMinutes;
  final int servings;
  final List<RecipeIngredient> ingredients;
  final List<String> steps;

  factory Recipe.fromJson(Map<String, dynamic> json) {
    final orderedSteps =
        (json['steps'] as List)
            .map((step) => step as Map<String, dynamic>)
            .toList()
          ..sort(
            (a, b) => (a['stepOrder'] as num).compareTo(b['stepOrder'] as num),
          );

    return Recipe(
      id: json['recipeId'] as String,
      name: json['name'] as String,
      category: json['category'] as String,
      cookTimeMinutes: (json['cookTimeMinutes'] as num).toInt(),
      servings: (json['servings'] as num).toInt(),
      ingredients: (json['ingredients'] as List)
          .map(
            (item) => RecipeIngredient.fromJson(item as Map<String, dynamic>),
          )
          .toList(),
      steps: orderedSteps.map((step) => step['content'] as String).toList(),
    );
  }
}
