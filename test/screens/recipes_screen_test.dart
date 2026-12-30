import 'dart:async';
import 'dart:convert';

import 'package:bep_co_san/screens/cooking_screen.dart';
import 'package:bep_co_san/screens/recipe_detail_screen.dart';
import 'package:bep_co_san/screens/recipes_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

const summary = {
  'recipeId': 'trung_luoc',
  'name': 'Trứng luộc',
  'category': 'Món đơn giản',
  'cookTimeMinutes': 10,
  'servings': 1,
  'difficulty': 'Dễ',
  'description': 'Fixture API',
  'imageAsset': null,
};

final detail = {
  ...summary,
  'ingredients': [
    {
      'ingredientId': 'muoi_api',
      'name': 'Muối API',
      'quantity': 0.5,
      'unit': 'g',
    },
  ],
  'steps': [
    {'stepOrder': 2, 'content': 'Vớt trứng.'},
    {'stepOrder': 1, 'content': 'Đun nước.'},
  ],
};

http.Response jsonResponse(Object value) =>
    http.Response.bytes(utf8.encode(jsonEncode(value)), 200);

Future<void> showScreen(WidgetTester tester, Widget screen) =>
    tester.pumpWidget(MaterialApp(home: Scaffold(body: screen)));

void main() {
  if (const String.fromEnvironment('API_BASE_URL').isEmpty) {
    testWidgets('missing API URL shows a retryable error without sample data', (
      tester,
    ) async {
      await showScreen(tester, const RecipesScreen());
      await tester.pumpAndSettle();
      expect(find.text('Không tải được công thức.'), findsOneWidget);
      expect(find.text('Thử lại'), findsOneWidget);
      expect(find.text('Trứng chiên cà chua'), findsNothing);
    });
    return;
  }

  testWidgets(
    'search and category reuse list Future; detail loads by ID and cooking uses ordered steps',
    (tester) async {
      final pendingDetail = Completer<http.Response>();
      var listRequests = 0;
      var detailRequests = 0;
      await http.runWithClient(
        () async {
          await showScreen(tester, const RecipesScreen());
          expect(find.byType(CircularProgressIndicator), findsOneWidget);
          await tester.pumpAndSettle();
          expect(find.text('Trứng luộc'), findsOneWidget);
          expect(find.text('Rau API'), findsOneWidget);
          expect(find.text('Trứng chiên cà chua'), findsNothing);

          await tester.enterText(find.byType(TextField), 'Trứng luộc');
          await tester.pumpAndSettle();
          await tester.tap(find.widgetWithText(ChoiceChip, 'Món đơn giản'));
          await tester.pumpAndSettle();
          final recipeCard = find.widgetWithText(ListTile, 'Trứng luộc');
          expect(recipeCard, findsOneWidget);
          expect(find.text('Rau API'), findsNothing);
          expect(listRequests, 1);

          await tester.tap(recipeCard);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 350));
          expect(find.byType(RecipeDetailScreen), findsOneWidget);
          expect(find.byType(CircularProgressIndicator), findsOneWidget);
          expect(detailRequests, 1);

          pendingDetail.complete(jsonResponse(detail));
          await tester.pumpAndSettle();
          expect(find.text('Muối API'), findsOneWidget);
          expect(find.text('0.5 g'), findsOneWidget);
          expect(find.text('Đun nước.'), findsOneWidget);
          expect(find.text('Vớt trứng.'), findsOneWidget);
          await tester.ensureVisible(find.text('Nấu theo từng bước'));
          await tester.tap(find.text('Nấu theo từng bước'));
          await tester.pumpAndSettle();
          expect(find.byType(CookingScreen), findsOneWidget);
          expect(find.text('Bước 1/2'), findsOneWidget);
          expect(find.text('Đun nước.'), findsOneWidget);
          await tester.tap(find.text('Bước tiếp'));
          await tester.pumpAndSettle();
          expect(find.text('Bước 2/2'), findsOneWidget);
          expect(find.text('Vớt trứng.'), findsOneWidget);
          expect(listRequests, 1);
          expect(detailRequests, 1);
        },
        () => MockClient((request) async {
          if (request.url.path == '/api/recipes') {
            listRequests++;
            return jsonResponse([
              summary,
              {
                ...summary,
                'recipeId': 'rau_api',
                'name': 'Rau API',
                'category': 'Món rau',
              },
            ]);
          }
          expect(request.url.path, '/api/recipes/trung_luoc');
          detailRequests++;
          return pendingDetail.future;
        }),
      );
    },
  );

  testWidgets('detail HTTP failure retries and renders the recovered recipe', (
    tester,
  ) async {
    var requests = 0;
    await http.runWithClient(
      () async {
        await showScreen(
          tester,
          const RecipeDetailScreen(recipeId: 'trung_luoc'),
        );
        await tester.pumpAndSettle();
        expect(find.text('Không tải được chi tiết món ăn.'), findsOneWidget);
        expect(find.textContaining('HTTP 503'), findsOneWidget);
        await tester.tap(find.text('Thử lại'));
        await tester.pumpAndSettle();
        expect(find.text('Muối API'), findsOneWidget);
        expect(requests, 2);
      },
      () => MockClient(
        (_) async => ++requests == 1
            ? http.Response('Unavailable', 503)
            : jsonResponse(detail),
      ),
    );
  });

  testWidgets('404 explains that the recipe does not exist', (tester) async {
    await http.runWithClient(() async {
      await showScreen(tester, const RecipeDetailScreen(recipeId: 'missing'));
      await tester.pumpAndSettle();
      expect(
        find.text('Món này không tồn tại hoặc đã bị xóa.'),
        findsOneWidget,
      );
      expect(find.text('Nấu theo từng bước'), findsNothing);
    }, () => MockClient((_) async => http.Response('Not found', 404)));
  });

  testWidgets('empty API ingredients and steps show explicit empty messages', (
    tester,
  ) async {
    await http.runWithClient(
      () async {
        await showScreen(
          tester,
          const RecipeDetailScreen(recipeId: 'trung_luoc'),
        );
        await tester.pumpAndSettle();
        expect(
          find.text('API chưa cung cấp nguyên liệu cho món này.'),
          findsOneWidget,
        );
        expect(
          find.text('API chưa cung cấp các bước nấu cho món này.'),
          findsOneWidget,
        );
        await tester.ensureVisible(find.text('Nấu theo từng bước'));
        await tester.tap(find.text('Nấu theo từng bước'));
        await tester.pumpAndSettle();
        expect(find.text('Món này chưa có hướng dẫn nấu.'), findsOneWidget);
      },
      () => MockClient(
        (_) async => jsonResponse({...summary, 'ingredients': [], 'steps': []}),
      ),
    );
  });

  testWidgets('empty recipe list has no sample fallback', (tester) async {
    await http.runWithClient(() async {
      await showScreen(tester, const RecipesScreen());
      await tester.pumpAndSettle();
      expect(find.text('API chưa có công thức.'), findsOneWidget);
      expect(find.byType(Card), findsNothing);
    }, () => MockClient((_) async => jsonResponse([])));
  });

  testWidgets('list error offers retry and then renders API recipes', (
    tester,
  ) async {
    var requests = 0;
    await http.runWithClient(
      () async {
        await showScreen(tester, const RecipesScreen());
        await tester.pumpAndSettle();
        expect(find.text('Không tải được công thức.'), findsOneWidget);
        await tester.tap(find.text('Thử lại'));
        await tester.pumpAndSettle();
        expect(find.text('Trứng luộc'), findsOneWidget);
        expect(requests, 2);
      },
      () => MockClient(
        (_) async => ++requests == 1
            ? http.Response('Unavailable', 503)
            : jsonResponse([summary]),
      ),
    );
  });
}
