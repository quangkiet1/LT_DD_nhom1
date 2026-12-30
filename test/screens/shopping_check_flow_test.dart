import 'dart:convert';

import 'package:bep_co_san/services/auth_controller.dart';
import 'package:bep_co_san/services/personal_services.dart';
import 'package:bep_co_san/screens/recipe_ingredients_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import '../support/memory_token_store.dart';
import '../services/auth_api_test.dart' show authJson, authUserJson;

void main() {
  if (const String.fromEnvironment('API_BASE_URL').isEmpty) return;
  testWidgets(
    'selected shortage then partial purchase refreshes check and retains remaining shortage',
    (tester) async {
      var available = 0;
      var inShopping = false;
      final posted = <num>[];
      final auth = AuthController(tokenStore: MemoryTokenStore('test-token'));
      final services = PersonalServices(auth);
      addTearDown(auth.dispose);
      addTearDown(services.dispose);
      await http.runWithClient(
        () async {
          await auth.restore();
          await tester.pumpWidget(
            MaterialApp(
              home: RecipeIngredientsScreen(
                auth: auth,
                recipeId: 'trung_luoc',
                repository: services.fridge,
                changes: services.changes,
                personal: services,
              ),
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('Thêm phần thiếu vào Đi chợ'));
          await tester.pumpAndSettle();
          expect(posted, [2]);
          await tester.tap(find.text('Mở Đi chợ'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Đã mua'));
          await tester.pumpAndSettle();
          await tester.enterText(
            find.byKey(const ValueKey('inventory.quantity')),
            '1',
          );
          await tester.tap(find.text('Xác nhận mua'));
          await tester.pumpAndSettle();
          expect(find.text('Danh sách đi chợ đang trống.'), findsOneWidget);
          await tester.pageBack();
          await tester.pumpAndSettle();
          expect(find.text('Có: 1 quả'), findsOneWidget);
          expect(find.text('Thiếu: 1 quả'), findsOneWidget);
          expect(posted, [2]);
        },
        () => MockClient((request) async {
          if (request.url.path == '/api/auth/me') return authJson(authUserJson);
          if (request.url.path.endsWith('/check')) {
            return authJson({
              'recipeId': 'trung_luoc',
              'hasIngredientData': true,
              'isEnough': false,
              'ingredients': [
                {
                  'ingredientId': 'egg',
                  'name': 'Trứng API',
                  'unit': 'quả',
                  'requiredQuantity': 2,
                  'availableQuantity': available,
                  'missingQuantity': 2 - available,
                  'isEnough': false,
                },
              ],
              'code': null,
              'message': null,
            });
          }
          if (request.url.path.endsWith('/bought')) {
            available = 1;
            inShopping = false;
            return authJson({
              'ingredientId': 'egg',
              'purchasedQuantity': 1,
              'availableQuantity': 1,
              'shoppingItemRemoved': true,
            });
          }
          if (request.method == 'POST') {
            posted.add((jsonDecode(request.body) as Map)['quantity'] as num);
            inShopping = true;
            return authJson({
              'ingredientId': 'egg',
              'name': 'Trứng API',
              'unit': 'quả',
              'quantity': 2,
            }, 201);
          }
          return authJson(
            inShopping
                ? [
                    {
                      'ingredientId': 'egg',
                      'name': 'Trứng API',
                      'unit': 'quả',
                      'quantity': 2,
                    },
                  ]
                : [],
          );
        }),
      );
    },
  );
}
