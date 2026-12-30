import 'dart:async';
import 'dart:convert';

import 'package:bep_co_san/models/cooking.dart';
import 'package:bep_co_san/services/auth_controller.dart';
import 'package:bep_co_san/services/cooking_api.dart';
import 'package:bep_co_san/services/cooking_controller.dart';
import 'package:bep_co_san/services/personal_api_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../support/memory_cooking_store.dart';
import '../support/memory_token_store.dart';
import 'auth_api_test.dart' show authJson, authUserJson;

const firstId = '3c65c329-f7aa-473c-8473-3ea84120a594';
const secondId = '48c2806d-59ef-46d4-a73b-c77b843b2251';
Map<String, dynamic> receiptJson(String id, {bool replay = false}) => {
  'requestId': id,
  'recipeId': 'trung_luoc',
  'cookedAt': '2026-12-30T03:00:00+00:00',
  'isReplay': replay,
};

CookingController controllerFor(
  MemoryCookingStore store,
  Future<CookingReceipt> Function(String) send, {
  String user = 'user-a',
  String Function()? newId,
}) => CookingController(
  userId: user,
  recipeId: ' trung_luoc ',
  store: store,
  send: send,
  isCurrentSession: () => true,
  newRequestId: newId ?? () => firstId,
);

void main() {
  test('lost reply persists ID before send and reuses it after reopening; new cook needs explicit intent', () async {
    final store = MemoryCookingStore();
    var calls = 0;
    final first = controllerFor(store, (id) async {
      calls++;
      expect(store.records['user-a/trung_luoc']?.requestId, firstId);
      throw const PersonalApiException('Kết nối bị mất.');
    });
    addTearDown(first.dispose);
    await first.load();
    expect(calls, 0);
    await first.confirm();
    expect(first.receipt, isNull);
    expect(first.error, isNotNull);
    final reopened = controllerFor(store, (id) async {
      calls++;
      expect(id, firstId);
      return CookingReceipt.fromJson(receiptJson(id, replay: true));
    });
    addTearDown(reopened.dispose);
    await reopened.load();
    expect(calls, 1);
    await reopened.confirm();
    expect(reopened.receipt?.isReplay, isTrue);
    final restored = controllerFor(store, (id) async {
      calls++;
      expect(id, secondId);
      return CookingReceipt.fromJson(receiptJson(id));
    }, newId: () => secondId);
    addTearDown(restored.dispose);
    await restored.load();
    expect(restored.receipt, isNotNull);
    await restored.confirm();
    expect(calls, 2); // no implicit repeat from success state
    await restored.confirm(newAttempt: true);
    expect(calls, 3);
    expect(restored.receipt?.requestId, secondId);
  });

  test(
    '409 shows all quantities; 503 retries same ID; concurrent taps send once',
    () async {
      final store = MemoryCookingStore();
      final pending = Completer<CookingReceipt>();
      var calls = 0;
      final controller = controllerFor(store, (id) async {
        calls++;
        expect(id, firstId);
        if (calls == 1) {
          throw const PersonalApiException(
            'Chưa đủ nguyên liệu.',
            statusCode: 409,
            code: 'insufficient_ingredients',
            data: {
              'check': {
                'recipeId': 'trung_luoc',
                'hasIngredientData': true,
                'isEnough': false,
                'code': null,
                'message': null,
                'ingredients': [
                  {
                    'ingredientId': 'trung_ga',
                    'name': 'Trứng gà',
                    'unit': 'quả',
                    'requiredQuantity': 2,
                    'availableQuantity': 1,
                    'missingQuantity': 1,
                    'isEnough': false,
                  },
                  {
                    'ingredientId': 'muoi',
                    'name': 'Muối',
                    'unit': 'g',
                    'requiredQuantity': 1,
                    'availableQuantity': 2,
                    'missingQuantity': 0,
                    'isEnough': true,
                  },
                ],
              },
            },
          );
        }
        if (calls == 2) {
          throw const PersonalApiException(
            'Đang bận.',
            statusCode: 503,
            code: 'inventory_busy',
          );
        }
        return pending.future;
      });
      addTearDown(controller.dispose);
      await controller.load();
      await controller.confirm();
      expect(controller.check?.ingredients.length, 2);
      expect(controller.check?.ingredients.first.missingQuantity, 1);
      expect(controller.receipt, isNull);
      await controller.confirm();
      expect(controller.receipt, isNull);
      final sending = controller.confirm();
      await Future<void>.delayed(Duration.zero);
      expect(controller.sending, isTrue);
      await controller.confirm();
      expect(calls, 3);
      pending.complete(CookingReceipt.fromJson(receiptJson(firstId)));
      await sending;
      expect(controller.receipt, isNotNull);
    },
  );

  test('failed secure storage blocks sending and other accounts never reuse pending ID', () async {
    final store = MemoryCookingStore()..failRead = true;
    var calls = 0;
    Future<CookingReceipt> send(String id) async {
      calls++;
      return CookingReceipt.fromJson(receiptJson(id));
    }

    final first = controllerFor(store, send);
    addTearDown(first.dispose);
    await first.load();
    await first.confirm();
    expect(calls, 0);
    store.failRead = false;
    store.failWrite = true;
    await first.load();
    await first.confirm();
    expect(calls, 0);
    store.failWrite = false;
    await first.confirm();
    final second = controllerFor(
      store,
      send,
      user: 'user-b',
      newId: () => secondId,
    );
    addTearDown(second.dispose);
    await second.load();
    expect(second.receipt, isNull);
    await second.confirm();
    expect(second.receipt?.requestId, secondId);
  });

  if (const String.fromEnvironment('API_BASE_URL').isEmpty) return;
  test('success receipt storage failure keeps confirmed result but blocks a new cook until saved', () async {
    final store = MemoryCookingStore();
    var calls = 0;
    final controller = controllerFor(store, (id) async {
      calls++;
      store.failWrite = true;
      return CookingReceipt.fromJson(receiptJson(id));
    });
    addTearDown(controller.dispose);
    await controller.load();
    await controller.confirm();
    expect(controller.receipt, isNotNull);
    expect(controller.warning, isNotNull);
    expect(controller.canStartNew, isFalse);
    await controller.confirm(newAttempt: true);
    expect(calls, 1);
    store.failWrite = false;
    await controller.retrySaveReceipt();
    expect(controller.warning, isNull);
    expect(controller.canStartNew, isTrue);
    expect(calls, 1);
  });
  test('cooked sends exact bearer route/body; errors and mismatched receipt never refresh stock', () {
    var status = 409;
    var changed = 0;
    var wrongReceipt = false;
    return http.runWithClient(
      () async {
        final auth = AuthController(tokenStore: MemoryTokenStore('test-token'));
        addTearDown(auth.dispose);
        await auth.restore();
        final api = CookingApi(
          PersonalApiClient(auth: auth),
          onConfirmed: () => changed++,
        );
        for (final code in [409, 503, 404, 400]) {
          status = code;
          await expectLater(
            api.confirm(' trung_luoc ', firstId),
            throwsA(isA<PersonalApiException>()),
          );
          expect(changed, 0);
        }
        status = 200;
        wrongReceipt = true;
        await expectLater(
          api.confirm('trung_luoc', firstId),
          throwsA(isA<FormatException>()),
        );
        expect(changed, 0);
        wrongReceipt = false;
        final result = await api.confirm('trung_luoc', firstId);
        expect(result.isReplay, isTrue);
        expect(changed, 1);
        status = 401;
        await expectLater(
          api.confirm('trung_luoc', firstId),
          throwsA(anything),
        );
        expect(auth.status, AuthStatus.guest);
      },
      () => MockClient((request) async {
        if (request.url.path == '/api/auth/me') return authJson(authUserJson);
        expect(request.method, 'POST');
        expect(request.url.path, '/api/recipes/trung_luoc/cooked');
        expect(request.headers['Authorization'], 'Bearer test-token');
        expect(jsonDecode(request.body), {'requestId': firstId});
        if (status == 401) return http.Response('', 401);
        if (status != 200) {
          return authJson({
            'code': 'request_id_conflict',
            'message': 'Chưa xác nhận.',
          }, status);
        }
        return authJson(
          receiptJson(wrongReceipt ? secondId : firstId, replay: true),
        );
      }),
    );
  });
}
