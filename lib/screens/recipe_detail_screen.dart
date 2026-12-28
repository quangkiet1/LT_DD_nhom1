import 'package:material_ui/material_ui.dart';

import '../data/ingredient_catalog.dart';
import '../models/recipe.dart';
import 'cooking_screen.dart';

class RecipeDetailScreen extends StatelessWidget {
  const RecipeDetailScreen({
    required this.recipe,
    super.key,
  });

  final Recipe recipe;

  String _formatQuantity(double quantity) {
    final text = quantity.toString();
    return text.endsWith('.0')
        ? text.substring(0, text.length - 2)
        : text;
  }

  Widget _ingredientRow(RecipeIngredient item) {
    final ingredient = ingredientById[item.ingredientId];

    return ListTile(
      title: Text(
        ingredient?.name ?? 'Chưa có mã: ${item.ingredientId}',
      ),
      trailing: Text(
        '${_formatQuantity(item.quantity)} ${ingredient?.unit.label ?? ''}',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(recipe.name)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            recipe.name,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            '${recipe.category} · '
            '${recipe.cookTimeMinutes} phút · '
            '${recipe.servings} khẩu phần',
          ),
          const SizedBox(height: 24),
          Text(
            'Nguyên liệu',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          for (final item in recipe.ingredients) _ingredientRow(item),
          const SizedBox(height: 24),
          Text(
            'Các bước nấu',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          for (var i = 0; i < recipe.steps.length; i++)
            ListTile(
              leading: CircleAvatar(child: Text('${i + 1}')),
              title: Text(recipe.steps[i]),
            ),
          const SizedBox(height: 20),
          FilledButton.icon(
            icon: const Icon(Icons.play_arrow),
            label: const Text('Nấu theo từng bước'),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => CookingScreen(recipe: recipe),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}