enum IngredientUnit {
  gram('g'),
  milliliter('ml'),
  piece('quả');

  const IngredientUnit(this.label);
  final String label;
}

class Ingredient {
  const Ingredient({
    required this.id,
    required this.name,
    required this.unit,
  });

  final String id;
  final String name;
  final IngredientUnit unit;
}