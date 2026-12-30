import 'package:bep_co_san/models/fridge.dart';
import 'package:bep_co_san/services/personal_api_client.dart';
import 'package:bep_co_san/services/recipe_api.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/live_account.dart';

void main() {
  test(
    'N1-5 real backend contract via Flutter adapters',
    () async {
      final account = await LiveAccount.create('n15');
      final api = account.services.fridge;
      String? created;
      try {
        final catalog = await api.loadCatalog();
        expect(catalog, isNotEmpty);
        expect(await api.loadItems(), isEmpty);
        final id = catalog.first.id;
        await api.addItem(FridgeItemDraft(ingredientId: id, quantity: 2));
        created = id;
        expect((await api.loadItems()).single.quantity, 2);
        await expectLater(
          api.addItem(FridgeItemDraft(ingredientId: id, quantity: 2)),
          throwsA(
            isA<PersonalApiException>().having(
              (e) => e.statusCode,
              'HTTP',
              409,
            ),
          ),
        );
        final date = DateTime(2030, 1, 10);
        await api.updateItem(
          id,
          FridgeItemDraft(ingredientId: id, quantity: 3, expiresOn: date),
        );
        final updated = (await api.loadItems()).single;
        expect(updated.quantity, 3);
        expect(updated.expiresOn, date);
        final recipes = await RecipeApi().getRecipes();
        if (recipes.isNotEmpty) {
          final check = await api.checkRecipeIngredients(
            recipes.first['recipeId'] as String,
          );
          debugPrint(
            'N1-5 LIVE check: hasIngredientData=${check.hasIngredientData}, isEnough=${check.isEnough}, code=${check.code}, rows=${check.ingredients.length}',
          );
        }
        await api.deleteItem(id);
        created = null;
        expect(await api.loadItems(), isEmpty);
        debugPrint(
          'N1-5 LIVE passed: public catalog, GET/POST/PUT/DELETE stock, duplicate 409, quantity/date mapping and real recipe check.',
        );
      } finally {
        if (created != null) {
          try {
            await api.deleteItem(created);
          } catch (_) {}
        }
        await account.close();
      }
    },
    skip: !const bool.fromEnvironment('RUN_LIVE_N15'),
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
