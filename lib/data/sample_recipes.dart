import '../models/recipe.dart';

const sampleRecipes = <Recipe>[
  Recipe(
    id: 'trung_chien_ca_chua',
    name: 'Trứng chiên cà chua',
    category: 'Món mặn',
    cookTimeMinutes: 15,
    servings: 2,
    ingredients: [
      RecipeIngredient(ingredientId: 'trung_ga', quantity: 2.0),
      RecipeIngredient(ingredientId: 'ca_chua', quantity: 150.0),
      RecipeIngredient(ingredientId: 'hanh_la', quantity: 10.0),
      RecipeIngredient(ingredientId: 'dau_an', quantity: 15.0),
    ],
    steps: [
      'Rửa cà chua và hành lá, sau đó thái nhỏ.',
      'Đập trứng vào bát và đánh đều.',
      'Xào cà chua với dầu đến khi mềm.',
      'Cho trứng vào chảo, đảo đến khi chín rồi thêm hành lá.',
    ],
  ),
  Recipe(
    id: 'dau_hu_sot_ca_chua',
    name: 'Đậu hũ sốt cà chua',
    category: 'Món mặn',
    cookTimeMinutes: 20,
    servings: 2,
    ingredients: [
      RecipeIngredient(ingredientId: 'dau_hu', quantity: 300.0),
      RecipeIngredient(ingredientId: 'ca_chua', quantity: 200.0),
      RecipeIngredient(ingredientId: 'toi', quantity: 10.0),
      RecipeIngredient(ingredientId: 'dau_an', quantity: 15.0),
      RecipeIngredient(ingredientId: 'nuoc_mam', quantity: 10.0),
    ],
    steps: [
      'Rửa cà chua, băm tỏi và cắt đậu hũ thành miếng.',
      'Phi tỏi với dầu, sau đó xào cà chua đến khi mềm.',
      'Cho đậu hũ và nước mắm vào, đun nhỏ lửa đến khi thấm.',
    ],
  ),
  Recipe(
    id: 'rau_muong_xao_toi',
    name: 'Rau muống xào tỏi',
    category: 'Món rau',
    cookTimeMinutes: 15,
    servings: 2,
    ingredients: [
      RecipeIngredient(ingredientId: 'rau_muong', quantity: 300.0),
      RecipeIngredient(ingredientId: 'toi', quantity: 15.0),
      RecipeIngredient(ingredientId: 'dau_an', quantity: 15.0),
      RecipeIngredient(ingredientId: 'nuoc_mam', quantity: 10.0),
    ],
    steps: [
      'Nhặt và rửa sạch rau muống; băm tỏi.',
      'Phi tỏi với dầu trong chảo.',
      'Cho rau vào xào, thêm nước mắm và đảo đến khi rau chín.',
    ],
  ),
];