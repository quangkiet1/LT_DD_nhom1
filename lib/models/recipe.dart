class RecipeIngredient {
  const RecipeIngredient({
    required this.ingredientId,
    required this.quantity,
  });

  final String ingredientId;
  final double quantity;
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
}