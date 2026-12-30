import 'dart:async';

import 'package:bep_co_san/models/fridge.dart';
import 'package:bep_co_san/services/fridge_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_fridge_repository.dart';

void main() {
  test('unconfigured is distinct from an empty successful inventory', () async {
    final controller = FridgeController();
    addTearDown(controller.dispose);
    await controller.load();
    expect(controller.phase, FridgePhase.notConnected);
    expect(controller.connected, isFalse);
    expect(
      await controller.save(
        const FridgeItemDraft(ingredientId: 'test', quantity: 1),
      ),
      isFalse,
    );
    expect(controller.phase, FridgePhase.notConnected);
  });

  test(
    'save locks duplicate submissions and reloads only after acknowledgement',
    () async {
      final repository = FakeFridgeRepository()
        ..writeCompletion = Completer<void>();
      final controller = FridgeController(repository: repository);
      addTearDown(controller.dispose);
      await controller.load();
      final saving = controller.save(
        const FridgeItemDraft(ingredientId: 'salt', quantity: 0.5),
      );
      expect(controller.saving, isTrue);
      expect(repository.loads, 1);
      expect(
        await controller.save(
          const FridgeItemDraft(ingredientId: 'salt', quantity: 0.5),
        ),
        isFalse,
      );
      expect(repository.writes, 1);
      repository.writeCompletion!.complete();
      expect(await saving, isTrue);
      expect(repository.loads, 2);
      expect(controller.saving, isFalse);
    },
  );

  test('failed write does not reload or claim success', () async {
    final repository = FakeFridgeRepository()..failWrite = true;
    final controller = FridgeController(repository: repository);
    addTearDown(controller.dispose);
    await controller.load();
    expect(
      await controller.save(
        const FridgeItemDraft(ingredientId: 'salt', quantity: 1),
      ),
      isFalse,
    );
    expect(repository.loads, 1);
    expect(controller.actionError, isNotNull);
  });

  test('successful write followed by failed refresh can retry read without resending write', () async {
    final repository = FakeFridgeRepository();
    final controller = FridgeController(repository: repository);
    addTearDown(controller.dispose);
    await controller.load();
    repository.failLoad = true;
    expect(
      await controller.save(
        const FridgeItemDraft(ingredientId: 'salt', quantity: 1),
      ),
      isTrue,
    );
    expect(controller.phase, FridgePhase.error);
    repository.failLoad = false;
    await controller.load();
    expect(controller.phase, FridgePhase.ready);
    expect(repository.writes, 1);
  });

  test('edit forwards stock ID, fractional amount and date, then reloads; delete reloads too', () async {
    final repository = FakeFridgeRepository();
    final controller = FridgeController(repository: repository);
    addTearDown(controller.dispose);
    await controller.load();
    final date = DateTime(2030, 1, 5);
    expect(
      await controller.save(
        FridgeItemDraft(ingredientId: 'salt', quantity: 1.25, expiresOn: date),
        itemId: 'stock-id',
      ),
      isTrue,
    );
    expect(repository.lastItemId, 'stock-id');
    expect(repository.lastDraft?.quantity, 1.25);
    expect(repository.lastDraft?.expiresOn, date);
    expect(repository.loads, 2);
    expect(await controller.remove('stock-id'), isTrue);
    expect(repository.loads, 3);
  });
}
