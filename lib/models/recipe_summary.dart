class RecipeSummary {
  const RecipeSummary({
    required this.recipeId,
    required this.name,
    required this.category,
    required this.cookTimeMinutes,
    required this.servings,
  });

  final String recipeId;
  final String name;
  final String category;
  final int cookTimeMinutes;
  final int servings;

  factory RecipeSummary.fromJson(Map<String, dynamic> json) {
    return RecipeSummary(
      recipeId: json['recipeId'] as String,
      name: json['name'] as String,
      category: json['category'] as String,
      cookTimeMinutes: (json['cookTimeMinutes'] as num).toInt(),
      servings: (json['servings'] as num).toInt(),
    );
  }
}