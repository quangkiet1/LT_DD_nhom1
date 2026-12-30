import 'dart:async';
import 'dart:convert';

import 'package:bep_co_san/services/auth_controller.dart';
import 'package:bep_co_san/services/personal_services.dart';
import 'package:bep_co_san/services/personal_api_client.dart';
import 'package:bep_co_san/services/shopping_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../support/memory_token_store.dart';
import 'auth_api_test.dart' show authJson, authUserJson;

void main() {
  if (const String.fromEnvironment('API_BASE_URL').isEmpty) return;
  test('shopping replace accepts 201/200; bought waits for real receipt before invalidating stock', () {
    var posts = 0;
    final bought = Completer<http.Response>();
    return http.runWithClient(
      () async {
        final auth = AuthController(tokenStore: MemoryTokenStore('test-token'));
        addTearDown(auth.dispose);
        await auth.restore();
        final services = PersonalServices(auth);
        addTearDown(services.dispose);
        await services.shopping.addOrReplace('trung_ga', 2);
        await services.shopping.addOrReplace('trung_ga', 2);
        expect(posts, 2);
        final controller = ShoppingController(repository: services.shopping);
        addTearDown(controller.dispose);
        await controller.load();
        final pending = controller.bought('trung_ga', 1.5);
        expect(controller.saving, isTrue);
        expect(services.changes.stockRevision, 0);
        bought.complete(
          authJson({
            'ingredientId': 'trung_ga',
            'purchasedQuantity': 1.5,
            'availableQuantity': 3.5,
            'shoppingItemRemoved': true,
          }),
        );
        final receipt = await pending;
        expect(receipt?.purchasedQuantity, 1.5);
        expect(services.changes.stockRevision, 1);
        expect(controller.saving, isFalse);
      },
      () => MockClient((request) async {
        if (request.url.path == '/api/auth/me') return authJson(authUserJson);
        expect(request.headers['Authorization'], 'Bearer test-token');
        if (request.url.path.endsWith('/bought')) {
          expect(jsonDecode(request.body), {'quantity': 1.5});
          return bought.future;
        }
        if (request.method == 'POST') {
          expect(jsonDecode(request.body), {
            'ingredientId': 'trung_ga',
            'quantity': 2,
          });
          return authJson({
            'ingredientId': 'trung_ga',
            'name': 'Trứng gà',
            'unit': 'quả',
            'quantity': 2,
          }, ++posts == 1 ? 201 : 200);
        }
        return authJson([
          {
            'ingredientId': 'trung_ga',
            'name': 'Trứng gà',
            'unit': 'quả',
            'quantity': 2,
          },
        ]);
      }),
    );
  });

  test('bought 404/409/503 cannot claim success or emit stock changes', () {
    var status = 404;
    return http.runWithClient(
      () async {
        final auth = AuthController(tokenStore: MemoryTokenStore('test-token'));
        addTearDown(auth.dispose);
        await auth.restore();
        final services = PersonalServices(auth);
        addTearDown(services.dispose);
        final controller = ShoppingController(repository: services.shopping);
        addTearDown(controller.dispose);
        for (final code in [404, 409, 503]) {
          status = code;
          expect(await controller.bought('trung_ga', 1), isNull);
          expect(controller.actionError, isNotNull);
          expect(services.changes.stockRevision, 0);
        }
        await expectLater(
          services.shopping.updateQuantity('trung_ga', 0),
          throwsA(isA<PersonalApiException>()),
        );
      },
      () => MockClient(
        (request) async => request.url.path == '/api/auth/me'
            ? authJson(authUserJson)
            : authJson({
                'code': 'test_error',
                'message': 'Không thay đổi tồn.',
              }, status),
      ),
    );
  });
}
