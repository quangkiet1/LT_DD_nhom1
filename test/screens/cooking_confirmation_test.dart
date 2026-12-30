import 'dart:async';

import 'package:bep_co_san/models/cooking.dart';
import 'package:bep_co_san/screens/cooking_confirmation_screen.dart';
import 'package:bep_co_san/services/cooking_controller.dart';
import 'package:bep_co_san/services/auth_controller.dart';
import 'package:bep_co_san/services/personal_services.dart';
import 'package:bep_co_san/services/personal_api_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../services/cooking_test.dart' show firstId, receiptJson;
import '../support/memory_cooking_store.dart';
import '../support/memory_token_store.dart';

void main() {
  testWidgets(
    'guest confirmation requires login before accessing personal cooking state',
    (tester) async {
      final auth = AuthController(tokenStore: MemoryTokenStore());
      await auth.restore();
      final personal = PersonalServices(
        auth,
        cookingStore: MemoryCookingStore(),
      );
      addTearDown(() => {personal.dispose(), auth.dispose()});
      await tester.pumpWidget(
        MaterialApp(
          home: CookingConfirmationScreen(
            personal: personal,
            recipeId: 'trung_luoc',
            recipeName: 'Trứng luộc',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Đăng nhập'), findsOneWidget);
      expect(find.byKey(const ValueKey('cooking.confirm')), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    '409 renders server quantities and a retry instead of success on a phone-sized view',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final controller = CookingController(
        userId: 'user-a',
        recipeId: 'trung_luoc',
        store: MemoryCookingStore(),
        isCurrentSession: () => true,
        newRequestId: () => firstId,
        send: (_) async => throw const PersonalApiException(
          'Tủ không đủ nguyên liệu; chưa trừ tồn.',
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
                  'availableQuantity': 0.5,
                  'missingQuantity': 1.5,
                  'isEnough': false,
                },
              ],
            },
          },
        ),
      );
      addTearDown(controller.dispose);
      await controller.load();
      await controller.confirm();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CookingConfirmationBody(
              controller: controller,
              recipeName: 'Trứng luộc',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Cần: 2 quả'), findsOneWidget);
      expect(find.text('Có: 0.5 quả'), findsOneWidget);
      expect(find.text('Thiếu: 1.5 quả'), findsOneWidget);
      expect(find.text('Thử lại'), findsOneWidget);
      expect(find.text('Máy chủ đã xác nhận nấu thành công.'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'cooking requires explicit confirmation, locks pending request and shows only acknowledged success',
    (tester) async {
      var calls = 0;
      final response = Completer<CookingReceipt>();
      final controller = CookingController(
        userId: 'test-user',
        recipeId: 'trung_luoc',
        store: MemoryCookingStore(),
        isCurrentSession: () => true,
        newRequestId: () => firstId,
        send: (id) {
          calls++;
          return response.future;
        },
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CookingConfirmationBody(
              controller: controller,
              recipeName: 'Trứng luộc',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(calls, 0);
      await tester.tap(find.text('Xác nhận đã nấu'));
      await tester.pumpAndSettle();
      expect(calls, 0);
      await tester.tap(find.text('Hủy'));
      await tester.pumpAndSettle();
      expect(calls, 0);
      await tester.tap(find.text('Xác nhận đã nấu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Xác nhận'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(calls, 1);
      expect(find.text('Máy chủ đã xác nhận nấu thành công.'), findsNothing);
      expect(
        tester
            .widget<FilledButton>(find.byKey(const ValueKey('cooking.confirm')))
            .onPressed,
        isNull,
      );
      response.complete(CookingReceipt.fromJson(receiptJson(firstId)));
      await tester.pumpAndSettle();
      expect(find.text('Máy chủ đã xác nhận nấu thành công.'), findsOneWidget);
      expect(find.text('Xác nhận lần nấu mới'), findsOneWidget);
      expect(calls, 1);
    },
  );
}
