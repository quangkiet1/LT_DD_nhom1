import 'package:material_ui/material_ui.dart';

import '../models/fridge.dart';
import '../services/auth_controller.dart';
import '../services/fridge_repository.dart';
import '../services/personal_services.dart';
import '../widgets/personal_feature_gate.dart';
import 'shopping_screen.dart';

class RecipeIngredientsScreen extends StatelessWidget {
  const RecipeIngredientsScreen({
    required this.auth,
    required this.recipeId,
    this.repository,
    this.changes,
    this.personal,
    super.key,
  });
  final AuthController auth;
  final String recipeId;
  final FridgeRepository? repository;
  final InventoryChanges? changes;
  final PersonalServices? personal;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Kiểm tra nguyên liệu')),
    body: PersonalFeatureGate(
      auth: auth,
      featureName: 'kiểm tra nguyên liệu',
      child: _IngredientCheck(
        recipeId: recipeId,
        repository: repository,
        changes: changes,
        personal: personal,
      ),
    ),
  );
}

class _IngredientCheck extends StatefulWidget {
  const _IngredientCheck({
    required this.recipeId,
    this.repository,
    this.changes,
    this.personal,
  });
  final String recipeId;
  final FridgeRepository? repository;
  final InventoryChanges? changes;
  final PersonalServices? personal;
  @override
  State<_IngredientCheck> createState() => _IngredientCheckState();
}

class _IngredientCheckState extends State<_IngredientCheck> {
  Future<RecipeStockCheck>? _future;
  late int _revision;
  Set<String>? _selected;
  bool _adding = false;
  String? _message;
  @override
  void initState() {
    super.initState();
    _future = widget.repository?.checkRecipeIngredients(widget.recipeId);
    _revision = widget.changes?.stockRevision ?? 0;
    widget.changes?.addListener(_changed);
  }

  void _changed() {
    final revision = widget.changes!.stockRevision;
    if (_revision == revision) return;
    _revision = revision;
    _reload();
  }

  void _reload() {
    if (mounted) {
      setState(() {
        _future = widget.repository?.checkRecipeIngredients(widget.recipeId);
        _selected = null;
      });
    }
  }

  Future<void> _addMissing(RecipeStockCheck result) async {
    final personal = widget.personal;
    if (personal == null || _adding || !result.hasIngredientData) return;
    final userId = personal.auth.user?.userId;
    final selected = result.ingredients
        .where(
          (e) => e.missingQuantity > 0 && _selected!.contains(e.ingredientId),
        )
        .toList();
    if (selected.isEmpty) return;
    setState(() {
      _adding = true;
      _message = null;
    });
    var acknowledged = 0;
    try {
      for (final item in selected) {
        if (!mounted || personal.auth.user?.userId != userId) return;
        await personal.shopping.addOrReplace(
          item.ingredientId,
          item.missingQuantity,
        );
        acknowledged++;
      }
      if (mounted) {
        setState(() => _message = 'Đã cập nhật $acknowledged mục đi chợ.');
      }
    } catch (error) {
      if (mounted) {
        setState(
          () => _message =
              'Đã xác nhận $acknowledged/${selected.length} mục. $error',
        );
      }
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  void _openShopping() {
    final personal = widget.personal!;
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('Đi chợ')),
          body: PersonalFeatureGate(
            auth: personal.auth,
            featureName: 'Đi chợ',
            child: ShoppingScreen(
              repository: personal.shopping,
              changes: personal.changes,
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    widget.changes?.removeListener(_changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_future == null) {
      return const Center(
        child: Text('Chưa kết nối dịch vụ kiểm tra nguyên liệu.'),
      );
    }
    return FutureBuilder<RecipeStockCheck>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Chưa kiểm tra được nguyên liệu.'),
                  Text('${snapshot.error}', textAlign: TextAlign.center),
                  TextButton(onPressed: _reload, child: const Text('Thử lại')),
                ],
              ),
            ),
          );
        }
        final result = snapshot.data!;
        _selected ??= result.ingredients
            .where((e) => e.missingQuantity > 0)
            .map((e) => e.ingredientId)
            .toSet();
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              !result.hasIngredientData
                  ? result.message ??
                        'Công thức chưa có dữ liệu nguyên liệu hợp lệ.'
                  : result.isEnough
                  ? 'Tủ lạnh đủ nguyên liệu cho món này.'
                  : 'Tủ lạnh còn thiếu nguyên liệu.',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            for (final item in result.ingredients)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (widget.personal != null &&
                          result.hasIngredientData &&
                          item.missingQuantity > 0)
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Thêm mục này vào Đi chợ'),
                          value: _selected!.contains(item.ingredientId),
                          onChanged: _adding
                              ? null
                              : (value) => setState(() {
                                  if (value == true) {
                                    _selected!.add(item.ingredientId);
                                  } else {
                                    _selected!.remove(item.ingredientId);
                                  }
                                }),
                        ),
                      Text(
                        item.name,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        'Cần: ${formatFridgeQuantity(item.requiredQuantity)} ${item.unit}',
                      ),
                      Text(
                        'Có: ${formatFridgeQuantity(item.availableQuantity)} ${item.unit}',
                      ),
                      Text(
                        'Thiếu: ${formatFridgeQuantity(item.missingQuantity)} ${item.unit}',
                      ),
                    ],
                  ),
                ),
              ),
            if (widget.personal != null &&
                result.hasIngredientData &&
                result.ingredients.any((e) => e.missingQuantity > 0))
              FilledButton(
                onPressed: _adding || _selected!.isEmpty
                    ? null
                    : () => _addMissing(result),
                child: Text(
                  _adding ? 'Đang thêm…' : 'Thêm phần thiếu vào Đi chợ',
                ),
              ),
            if (_message != null) Text(_message!),
            if (widget.personal != null)
              TextButton(
                onPressed: _adding ? null : _openShopping,
                child: const Text('Mở Đi chợ'),
              ),
            TextButton(
              onPressed: _adding ? null : _reload,
              child: const Text('Kiểm tra lại'),
            ),
          ],
        );
      },
    );
  }
}
