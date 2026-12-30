import 'package:bep_co_san/services/personal_api_client.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/live_account.dart';

void main() {
  test(
    'N1-6 actual bought amount leaves shortage in real server check',
    () async {
      final account = await LiveAccount.create('n16');
      String? ingredientId;
      try {
        final check = await account.services.fridge.checkRecipeIngredients(
          'trung_luoc',
        );
        final missing = check.ingredients.firstWhere(
          (e) => e.missingQuantity >= 0.02,
        );
        ingredientId = missing.ingredientId;
        final required = missing.missingQuantity;
        final bought = (required.toDouble() * 50).floor() / 100;
        await account.services.shopping.addOrReplace(ingredientId, required);
        await account.services.shopping.addOrReplace(ingredientId, required);
        expect(
          (await account.services.shopping.loadItems()).single.quantity,
          required,
        );
        final receipt = await account.services.shopping.markBought(
          ingredientId,
          bought,
        );
        expect(receipt.purchasedQuantity, bought);
        expect(await account.services.shopping.loadItems(), isEmpty);
        expect(
          (await account.services.fridge.loadItems()).single.quantity,
          bought,
        );
        await expectLater(
          account.services.shopping.markBought(ingredientId, bought),
          throwsA(
            isA<PersonalApiException>().having(
              (e) => e.statusCode,
              'HTTP',
              404,
            ),
          ),
        );
        final after = await account.services.fridge.checkRecipeIngredients(
          'trung_luoc',
        );
        final row = after.ingredients.firstWhere(
          (e) => e.ingredientId == ingredientId,
        );
        expect(after.isEnough, isFalse);
        expect(row.availableQuantity, bought);
        expect(row.missingQuantity, required - bought);
        debugPrint(
          'N1-6 LIVE passed: repeated POST replaces; actual bought=$bought; check remaining shortage=${row.missingQuantity}; duplicate bought 404 did not add stock.',
        );
      } finally {
        if (ingredientId != null) {
          try {
            await account.services.shopping.remove(ingredientId);
          } catch (_) {}
          try {
            await account.services.fridge.deleteItem(ingredientId);
          } catch (_) {}
        }
        await account.close();
      }
    },
    skip: !const bool.fromEnvironment('RUN_LIVE_N16'),
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
