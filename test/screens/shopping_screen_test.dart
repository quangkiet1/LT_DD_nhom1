import 'dart:async';

import 'package:bep_co_san/models/shopping.dart';
import 'package:bep_co_san/screens/shopping_screen.dart';
import 'package:bep_co_san/services/shopping_api.dart';
import 'package:bep_co_san/services/shopping_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _Repository implements ShoppingRepository {
  List<ShoppingItem> rows = [
    const ShoppingItem(
      ingredientId: 'egg',
      name: 'Trứng API',
      unit: 'quả',
      quantity: 2,
    ),
  ];
  final completion = Completer<BoughtReceipt>();
  num? actual;
  int loads = 0;
  @override
  Future<List<ShoppingItem>> loadItems() async {
    loads++;
    return rows;
  }

  @override
  Future<BoughtReceipt> markBought(String id, num quantity) {
    actual = quantity;
    return completion.future;
  }

  @override
  Future<void> updateQuantity(String id, num quantity) async {}
  @override
  Future<void> addOrReplace(String id, num quantity) async {}
  @override
  Future<void> remove(String id) async {}
}

void main() {
  testWidgets(
    'actual bought quantity is required and no list refresh happens before receipt',
    (tester) async {
      final repository = _Repository();
      final controller = ShoppingController(repository: repository);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: ShoppingScreen(controller: controller)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Đã mua'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextFormField>(
              find.byKey(const ValueKey('inventory.quantity')),
            )
            .controller
            ?.text,
        isEmpty,
      );
      await tester.enterText(
        find.byKey(const ValueKey('inventory.quantity')),
        '1',
      );
      await tester.tap(find.text('Xác nhận mua'));
      await tester.pump();
      expect(repository.actual, 1);
      expect(controller.saving, isTrue);
      expect(repository.loads, 1);
      repository.rows = [];
      repository.completion.complete(
        const BoughtReceipt(
          ingredientId: 'egg',
          purchasedQuantity: 1,
          availableQuantity: 1,
          shoppingItemRemoved: true,
        ),
      );
      await tester.pumpAndSettle();
      expect(repository.loads, 2);
      expect(find.text('Danh sách đi chợ đang trống.'), findsOneWidget);
      expect(find.textContaining('Đã mua 1 quả'), findsOneWidget);
    },
  );
}
