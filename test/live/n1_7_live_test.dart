import 'package:bep_co_san/models/fridge.dart';
import 'package:bep_co_san/services/cooking_api.dart';
import 'package:bep_co_san/services/cooking_controller.dart';
import 'package:bep_co_san/services/personal_api_client.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/live_account.dart';
import '../support/memory_cooking_store.dart';

void main() {
  test(
    'N1-7 live shortage -> replenish -> same ID success -> replay does not deduct twice',
    () async {
      final account = await LiveAccount.create('n17');
      final stock = account.services.fridge;
      final api = CookingApi(
        account.services.client,
        onConfirmed: account.services.changes.stockChanged,
      );
      final controller = CookingController(
        userId: account.auth.user!.userId,
        recipeId: ' trung_luoc ',
        store: MemoryCookingStore(),
        isCurrentSession: () => true,
        send: (id) => api.confirm(' trung_luoc ', id),
      );
      final ownIngredients = <String>[];
      try {
        await controller.load();
        await controller.confirm();
        expect(controller.receipt, isNull);
        expect(controller.errorCode, 'insufficient_ingredients');
        final check = controller.check!;
        expect(check.isEnough, isFalse);
        expect(check.ingredients, isNotEmpty);
        for (final row in check.ingredients) {
          await stock.addItem(
            FridgeItemDraft(
              ingredientId: row.ingredientId,
              quantity: row.requiredQuantity.toDouble(),
            ),
          );
          ownIngredients.add(row.ingredientId);
        }
        final revision = account.services.changes.stockRevision;
        await controller.confirm();
        final first = controller.receipt!;
        expect(first.isReplay, isFalse);
        expect(account.services.changes.stockRevision, revision + 1);
        final after = await stock.loadItems();
        expect(after.every((row) => row.quantity == 0), isTrue);
        final replay = await api.confirm('trung_luoc', first.requestId);
        expect(replay.isReplay, isTrue);
        expect(replay.cookedAt, first.cookedAt);
        final afterReplay = await stock.loadItems();
        expect(afterReplay.every((row) => row.quantity == 0), isTrue);
        await expectLater(
          api.confirm('recipe_absent_flutter_n17', first.requestId),
          throwsA(isA<PersonalApiException>()),
        );
        debugPrint(
          'N1-7 LIVE passed: shortage 409, same pending ID after replenishment 200, '
          'replay 200/isReplay=true/same cookedAt; stock remains zero, no second deduction.',
        );
      } finally {
        controller.dispose();
        for (final id in ownIngredients) {
          try {
            await stock.deleteItem(id);
          } catch (_) {}
        }
        await account.close();
      }
    },
    skip: !const bool.fromEnvironment('RUN_LIVE_N17'),
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
