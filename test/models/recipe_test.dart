import 'package:bep_co_san/models/recipe.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'detail uses API ingredient names, fractional amounts and sorted steps',
    () {
      final recipe = Recipe.fromJson({
        'recipeId': 'trung_luoc',
        'name': 'Trứng luộc',
        'category': 'Món đơn giản',
        'cookTimeMinutes': 10,
        'servings': 1,
        'ingredients': [
          {
            'ingredientId': 'muoi_api',
            'name': 'Muối từ API',
            'quantity': 0.5,
            'unit': 'g',
          },
        ],
        'steps': [
          {'stepOrder': 2, 'content': 'Vớt trứng.'},
          {'stepOrder': 1, 'content': 'Đun nước.'},
        ],
      });

      expect(recipe.id, 'trung_luoc');
      expect(recipe.ingredients.single.name, 'Muối từ API');
      expect(recipe.ingredients.single.quantity, 0.5);
      expect(recipe.ingredients.single.unit, 'g');
      expect(recipe.steps, ['Đun nước.', 'Vớt trứng.']);
    },
  );

  test('empty detail arrays stay empty', () {
    final recipe = Recipe.fromJson({
      'recipeId': 'trung_luoc',
      'name': 'Trứng luộc',
      'category': 'Món đơn giản',
      'cookTimeMinutes': 10,
      'servings': 1,
      'ingredients': [],
      'steps': [],
    });
    expect(recipe.ingredients, isEmpty);
    expect(recipe.steps, isEmpty);
  });
}
