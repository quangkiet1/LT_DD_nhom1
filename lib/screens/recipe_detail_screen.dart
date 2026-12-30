import 'package:material_ui/material_ui.dart';

import '../models/recipe.dart';
import '../services/recipe_api.dart';
import '../services/personal_services.dart';
import 'cooking_screen.dart';
import 'recipe_ingredients_screen.dart';

class RecipeDetailScreen extends StatefulWidget {
  const RecipeDetailScreen({required this.recipeId, this.personal, super.key});

  final String recipeId;
  final PersonalServices? personal;

  @override
  State<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends State<RecipeDetailScreen> {
  late Future<Recipe?> _recipeFuture;

  @override
  void initState() {
    super.initState();
    _recipeFuture = _loadRecipe();
  }

  Future<Recipe?> _loadRecipe() async {
    final row = await RecipeApi().getRecipeById(widget.recipeId);
    return row == null ? null : Recipe.fromJson(row);
  }

  String _formatQuantity(double quantity) {
    final text = quantity.toString();
    return text.endsWith('.0') ? text.substring(0, text.length - 2) : text;
  }

  Widget _ingredientRow(RecipeIngredient item) {
    return ListTile(
      title: Text(item.name ?? 'Chưa có tên: ${item.ingredientId}'),
      trailing: Text('${_formatQuantity(item.quantity)} ${item.unit ?? ''}'),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Recipe?>(
      future: _recipeFuture,
      builder: (context, snapshot) {
        final recipe = snapshot.data;
        final Widget body;
        if (snapshot.connectionState != ConnectionState.done) {
          body = const Center(child: CircularProgressIndicator());
        } else if (snapshot.hasError) {
          body = Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Không tải được chi tiết món ăn.'),
                  Text('${snapshot.error}', textAlign: TextAlign.center),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _recipeFuture = _loadRecipe();
                      });
                    },
                    child: const Text('Thử lại'),
                  ),
                ],
              ),
            ),
          );
        } else if (recipe == null) {
          body = const Center(
            child: Text('Món này không tồn tại hoặc đã bị xóa.'),
          );
        } else {
          body = _buildRecipe(recipe);
        }
        return Scaffold(
          appBar: AppBar(title: Text(recipe?.name ?? 'Chi tiết công thức')),
          body: body,
        );
      },
    );
  }

  Widget _buildRecipe(Recipe recipe) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(recipe.name, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(
          '${recipe.category} · '
          '${recipe.cookTimeMinutes} phút · '
          '${recipe.servings} khẩu phần',
        ),
        const SizedBox(height: 24),
        Text('Nguyên liệu', style: Theme.of(context).textTheme.titleLarge),
        if (recipe.ingredients.isEmpty)
          const Text('API chưa cung cấp nguyên liệu cho món này.'),
        for (final item in recipe.ingredients) _ingredientRow(item),
        const SizedBox(height: 24),
        Text('Các bước nấu', style: Theme.of(context).textTheme.titleLarge),
        if (recipe.steps.isEmpty)
          const Text('API chưa cung cấp các bước nấu cho món này.'),
        for (var i = 0; i < recipe.steps.length; i++)
          ListTile(
            leading: CircleAvatar(child: Text('${i + 1}')),
            title: Text(recipe.steps[i]),
          ),
        const SizedBox(height: 20),
        if (widget.personal != null) ...[
          OutlinedButton.icon(
            icon: const Icon(Icons.fact_check_outlined),
            label: const Text('Kiểm tra nguyên liệu'),
            onPressed: () {
              final personal = widget.personal!;
              Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => RecipeIngredientsScreen(
                    auth: personal.auth,
                    recipeId: recipe.id,
                    repository: personal.fridge,
                    changes: personal.changes,
                    personal: personal,
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
        ],
        FilledButton.icon(
          icon: const Icon(Icons.play_arrow),
          label: const Text('Nấu theo từng bước'),
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    CookingScreen(recipe: recipe, personal: widget.personal),
              ),
            );
          },
        ),
      ],
    );
  }
}
