import 'package:material_ui/material_ui.dart';

import '../models/recipe_summary.dart';
import '../services/recipe_api.dart';
import '../services/personal_services.dart';
import 'recipe_detail_screen.dart';

class RecipesScreen extends StatefulWidget {
  const RecipesScreen({this.personal, super.key});
  final PersonalServices? personal;

  @override
  State<RecipesScreen> createState() => _RecipesScreenState();
}

class _RecipesScreenState extends State<RecipesScreen> {
  String searchQuery = '';
  String selectedCategory = 'Tất cả';

  late Future<List<RecipeSummary>> _recipesFuture;

  @override
  void initState() {
    super.initState();
    _recipesFuture = _loadRecipes();
  }

  Future<List<RecipeSummary>> _loadRecipes() async {
    final rows = await RecipeApi().getRecipes();
    return rows.map(RecipeSummary.fromJson).toList();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<RecipeSummary>>(
      future: _recipesFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Không tải được công thức.'),
                Text('${snapshot.error}', textAlign: TextAlign.center),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _recipesFuture = _loadRecipes();
                    });
                  },
                  child: const Text('Thử lại'),
                ),
              ],
            ),
          );
        }

        final recipes = snapshot.data ?? const <RecipeSummary>[];
        if (recipes.isEmpty) {
          return const Center(child: Text('API chưa có công thức.'));
        }

        final categories = [
          'Tất cả',
          ...recipes.map((recipe) => recipe.category).toSet(),
        ];

        final query = searchQuery.trim().toLowerCase();
        final visibleRecipes = recipes.where((recipe) {
          final matchesName = recipe.name.toLowerCase().contains(query);
          final matchesCategory =
              selectedCategory == 'Tất cả' ||
              recipe.category == selectedCategory;
          return matchesName && matchesCategory;
        });

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Công thức món Việt',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 12),
            TextField(
              decoration: const InputDecoration(
                labelText: 'Tìm theo tên món',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (value) {
                setState(() => searchQuery = value);
              },
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                for (final category in categories)
                  ChoiceChip(
                    label: Text(category),
                    selected: selectedCategory == category,
                    onSelected: (_) {
                      setState(() => selectedCategory = category);
                    },
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (visibleRecipes.isEmpty)
              const Text('Không tìm thấy món phù hợp.'),
            for (final recipe in visibleRecipes)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.restaurant_menu),
                  title: Text(recipe.name),
                  subtitle: Text(
                    '${recipe.cookTimeMinutes} phút · '
                    '${recipe.servings} khẩu phần',
                  ),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => RecipeDetailScreen(
                          recipeId: recipe.recipeId,
                          personal: widget.personal,
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        );
      },
    );
  }
}
