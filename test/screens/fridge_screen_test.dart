import 'dart:async';

import 'package:bep_co_san/models/fridge.dart';
import 'package:bep_co_san/screens/fridge_screen.dart';
import 'package:bep_co_san/screens/recipe_ingredients_screen.dart';
import 'package:bep_co_san/services/auth_controller.dart';
import 'package:bep_co_san/services/fridge_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import '../services/auth_api_test.dart'
    show authJson, authUserJson, authLoginJson;
import '../support/fake_fridge_repository.dart';
import '../support/memory_token_store.dart';

Future<void> showFridge(WidgetTester tester, {FridgeController? controller}) =>
    tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: FridgeScreen(controller: controller)),
      ),
    );

void main() {
  testWidgets('without a repository the UI does not pretend fridge is empty', (
    tester,
  ) async {
    await showFridge(tester);
    await tester.pumpAndSettle();
    expect(find.text('Tủ lạnh chưa được kết nối với dịch vụ.'), findsOneWidget);
    expect(find.text('Tủ lạnh đang trống.'), findsNothing);
    expect(
      tester
          .widget<FilledButton>(find.byKey(const ValueKey('fridge.add')))
          .onPressed,
      isNull,
    );
  });

  testWidgets(
    'add waits for acknowledgement then reloads, edit and delete use item ingredient ID',
    (tester) async {
      final repository = FakeFridgeRepository()
        ..catalog = [
          const FridgeIngredient(id: 'salt', name: 'Muối danh mục', unit: 'g'),
        ]
        ..writeCompletion = Completer<void>();
      final controller = FridgeController(repository: repository);
      addTearDown(controller.dispose);
      await showFridge(tester, controller: controller);
      await tester.pumpAndSettle();
      expect(find.text('Tủ lạnh đang trống.'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('fridge.add')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('fridge.ingredient')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Muối danh mục').last);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('fridge.quantity')),
        '0,5',
      );
      await tester.tap(find.byKey(const ValueKey('fridge.save')));
      await tester.pump();
      expect(repository.loads, 1);
      expect(
        tester
            .widget<TextButton>(find.byKey(const ValueKey('fridge.save')))
            .onPressed,
        isNull,
      );
      repository.items = [
        const FridgeItem(
          id: 'salt',
          ingredientId: 'salt',
          name: 'Muối tồn',
          quantity: 0.5,
          unit: 'g',
        ),
      ];
      repository.writeCompletion!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Muối tồn'), findsOneWidget);
      expect(repository.loads, 2);
      expect(repository.lastDraft?.quantity, 0.5);

      repository.writeCompletion = null;
      await tester.tap(find.byTooltip('Sửa Muối tồn'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('fridge.quantity')),
        '1.25',
      );
      repository.items = [
        const FridgeItem(
          id: 'salt',
          ingredientId: 'salt',
          name: 'Muối tồn',
          quantity: 1.25,
          unit: 'g',
        ),
      ];
      await tester.tap(find.byKey(const ValueKey('fridge.save')));
      await tester.pumpAndSettle();
      expect(repository.lastItemId, 'salt');
      expect(repository.lastDraft?.quantity, 1.25);
      await tester.tap(find.byTooltip('Xóa Muối tồn'));
      await tester.pumpAndSettle();
      repository.items = [];
      await tester.tap(find.widgetWithText(TextButton, 'Xóa'));
      await tester.pumpAndSettle();
      expect(repository.loads, 4);
      expect(find.text('Tủ lạnh đang trống.'), findsOneWidget);
    },
  );

  testWidgets(
    'failed catalog can retry without substituting local sample ingredients',
    (tester) async {
      final repository = FakeFridgeRepository()..failCatalog = true;
      final controller = FridgeController(repository: repository);
      addTearDown(controller.dispose);
      await showFridge(tester, controller: controller);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('fridge.add')));
      await tester.pumpAndSettle();
      expect(find.text('Chưa tải được danh mục nguyên liệu.'), findsOneWidget);
      expect(find.text('Trứng gà'), findsNothing);
      repository.failCatalog = false;
      repository.catalog = [
        const FridgeIngredient(id: 'salt', name: 'Muối dịch vụ', unit: 'g'),
      ];
      await tester.tap(find.text('Thử lại'));
      await tester.pumpAndSettle();
      expect(repository.catalogLoads, 2);
    },
  );

  if (const String.fromEnvironment('API_BASE_URL').isEmpty) return;
  testWidgets(
    'guest must log in before checking; display exact quantities and opaque unit from API',
    (tester) async {
      final auth = AuthController(tokenStore: MemoryTokenStore());
      addTearDown(auth.dispose);
      final repository = FakeFridgeRepository()
        ..checkResult = const RecipeStockCheck(
          recipeId: 'recipe-id',
          hasIngredientData: true,
          isEnough: false,
          ingredients: [
            IngredientAvailability(
              ingredientId: 'salt',
              name: 'Muối dịch vụ',
              unit: 'đơn vị API',
              requiredQuantity: 2,
              availableQuantity: 0.5,
              missingQuantity: 1.5,
              isEnough: false,
            ),
          ],
        );
      await http.runWithClient(
        () async {
          await auth.restore();
          await tester.pumpWidget(
            MaterialApp(
              home: RecipeIngredientsScreen(
                auth: auth,
                recipeId: 'recipe-id',
                repository: repository,
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            find.text('Đăng nhập để sử dụng kiểm tra nguyên liệu'),
            findsOneWidget,
          );
          expect(repository.checks, 0);
          await auth.signIn(
            email: 'flutter@example.test',
            password: 'test-password',
          );
          await tester.pumpAndSettle();
          expect(repository.checkedRecipeId, 'recipe-id');
          expect(find.text('Cần: 2 đơn vị API'), findsOneWidget);
          expect(find.text('Có: 0.5 đơn vị API'), findsOneWidget);
          expect(find.text('Thiếu: 1.5 đơn vị API'), findsOneWidget);
        },
        () => MockClient(
          (request) async => request.url.path.endsWith('/login')
              ? authJson(authLoginJson)
              : authJson(authUserJson),
        ),
      );
    },
  );
}
