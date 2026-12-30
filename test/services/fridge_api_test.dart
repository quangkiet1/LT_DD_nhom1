import 'dart:convert';

import 'package:bep_co_san/models/fridge.dart';
import 'package:bep_co_san/services/auth_controller.dart';
import 'package:bep_co_san/services/fridge_api.dart';
import 'package:bep_co_san/services/personal_api_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../support/memory_token_store.dart';
import 'auth_api_test.dart' show authJson, authUserJson;

void main() {
  if (const String.fromEnvironment('API_BASE_URL').isEmpty) return;

  test('fridge CRUD uses ingredient ID, Bearer token and exact date-only bodies; catalog remains public', () {
    final calls = <String>[];
    return http.runWithClient(
      () async {
        final auth = AuthController(tokenStore: MemoryTokenStore('test-token'));
        addTearDown(auth.dispose);
        await auth.restore();
        final api = FridgeApi(PersonalApiClient(auth: auth));
        final catalog = await api.loadCatalog();
        expect(catalog.single.id, 'trung_ga');
        expect(catalog.single.unit, 'quả');
        expect((await api.loadItems()).single.quantity, 0);
        await api.addItem(
          const FridgeItemDraft(ingredientId: 'trung_ga', quantity: 2),
        );
        await api.updateItem(
          'trung_ga',
          FridgeItemDraft(
            ingredientId: 'trung_ga',
            quantity: 3,
            expiresOn: DateTime(2030, 1, 10),
          ),
        );
        await api.deleteItem('trung_ga');
        expect(calls, [
          'GET catalog',
          'GET fridge',
          'POST fridge',
          'PUT fridge',
          'DELETE fridge',
        ]);
      },
      () => MockClient((request) async {
        if (request.url.path == '/api/auth/me') return authJson(authUserJson);
        if (request.url.path == '/api/ingredients') {
          calls.add('GET catalog');
          expect(request.headers['Authorization'], isNull);
          return authJson([
            {
              'ingredientId': 'trung_ga',
              'name': 'Trứng gà',
              'group': 'Trứng',
              'unit': 'quả',
            },
          ]);
        }
        expect(request.headers['Authorization'], 'Bearer test-token');
        calls.add('${request.method} fridge');
        if (request.method == 'GET') {
          return authJson([
            {
              'ingredientId': 'trung_ga',
              'name': 'Trứng gà',
              'unit': 'quả',
              'quantity': 0,
              'nearestExpiryDate': null,
            },
          ]);
        }
        if (request.method == 'POST') {
          expect(jsonDecode(request.body), {
            'ingredientId': 'trung_ga',
            'quantity': 2,
            'nearestExpiryDate': null,
          });
          return authJson({
            'ingredientId': 'trung_ga',
            'name': 'Trứng gà',
            'unit': 'quả',
            'quantity': 2,
            'nearestExpiryDate': null,
          }, 201);
        }
        expect(request.url.path, '/api/fridge/trung_ga');
        if (request.method == 'PUT') {
          expect(jsonDecode(request.body), {
            'quantity': 3,
            'nearestExpiryDate': '2030-01-10',
          });
        }
        return http.Response('', 204);
      }),
    );
  });

  test('structured check 409 is missing recipe data, not enough stock; 404 can have no body', () {
    return http.runWithClient(
      () async {
        final auth = AuthController(tokenStore: MemoryTokenStore('test-token'));
        addTearDown(auth.dispose);
        await auth.restore();
        final api = FridgeApi(PersonalApiClient(auth: auth));
        final result = await api.checkRecipeIngredients('trung_luoc');
        expect(result.hasIngredientData, isFalse);
        expect(result.isEnough, isFalse);
        expect(result.code, 'recipe_ingredients_missing');
        await expectLater(
          api.checkRecipeIngredients('missing'),
          throwsA(
            isA<PersonalApiException>().having(
              (e) => e.statusCode,
              'status',
              404,
            ),
          ),
        );
      },
      () => MockClient((request) async {
        if (request.url.path == '/api/auth/me') return authJson(authUserJson);
        if (request.url.path.contains('/missing/')) {
          return http.Response('', 404);
        }
        return authJson({
          'recipeId': 'trung_luoc',
          'hasIngredientData': false,
          'isEnough': false,
          'ingredients': [],
          'code': 'recipe_ingredients_missing',
          'message': 'Công thức chưa có dữ liệu nguyên liệu.',
        }, 409);
      }),
    );
  });

  test('personal 401 clears existing session before returning an error', () {
    final store = MemoryTokenStore('test-token');
    return http.runWithClient(
      () async {
        final auth = AuthController(tokenStore: store);
        addTearDown(auth.dispose);
        await auth.restore();
        final api = FridgeApi(PersonalApiClient(auth: auth));
        await expectLater(api.loadItems(), throwsA(isA<Exception>()));
        expect(auth.status, AuthStatus.guest);
        expect(store.value, isNull);
      },
      () => MockClient(
        (request) async => request.url.path == '/api/auth/me'
            ? authJson(authUserJson)
            : http.Response('', 401),
      ),
    );
  });

  test(
    'quantity input enforces positive values, limit and two decimal places',
    () {
      expect(parseInventoryQuantity('1,25'), 1.25);
      for (final value in ['0', '-1', '1.234', '100000000', 'NaN', '1e2']) {
        expect(parseInventoryQuantity(value), isNull, reason: value);
      }
      expect(parseInventoryQuantity('99999999.99'), 99999999.99);
    },
  );
}
