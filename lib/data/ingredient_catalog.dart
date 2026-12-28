import '../models/ingredient.dart';

const ingredientCatalog = <Ingredient>[
  Ingredient(
    id: 'trung_ga',
    name: 'Trứng gà',
    unit: IngredientUnit.piece,
  ),
  Ingredient(
    id: 'ca_chua',
    name: 'Cà chua',
    unit: IngredientUnit.gram,
  ),
  Ingredient(
    id: 'hanh_la',
    name: 'Hành lá',
    unit: IngredientUnit.gram,
  ),
  Ingredient(
    id: 'dau_hu',
    name: 'Đậu hũ',
    unit: IngredientUnit.gram,
  ),
  Ingredient(
    id: 'rau_muong',
    name: 'Rau muống',
    unit: IngredientUnit.gram,
  ),
  Ingredient(
    id: 'toi',
    name: 'Tỏi',
    unit: IngredientUnit.gram,
  ),
  Ingredient(
    id: 'dau_an',
    name: 'Dầu ăn',
    unit: IngredientUnit.milliliter,
  ),
  Ingredient(
    id: 'nuoc_mam',
    name: 'Nước mắm',
    unit: IngredientUnit.milliliter,
  ),
];

// Tạo bảng tra cứu để tìm nguyên liệu theo ID.
final ingredientById = {
  for (final ingredient in ingredientCatalog) ingredient.id: ingredient,
};