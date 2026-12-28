import 'dart:async';
import 'dart:convert';

import 'package:bep_co_san/screens/recipe_detail_screen.dart';
import 'package:bep_co_san/screens/recipes_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'API status loads once and preserves sample filters and details',
    (tester) async {
      final response = Completer<http.Response>();
      var requests = 0;

      await http.runWithClient(
        () async {
          await tester.pumpWidget(
            const MaterialApp(home: Scaffold(body: RecipesScreen())),
          );
          expect(find.textContaining('Đang tải'), findsOneWidget);

          response.complete(
            http.Response.bytes(utf8.encode('[{"name":"Trứng luộc"}]'), 200),
          );
          await tester.pumpAndSettle();
          expect(find.text('Món đầu tiên từ API: Trứng luộc'), findsOneWidget);
          expect(find.text('Trứng chiên cà chua'), findsOneWidget);

          await tester.tap(find.widgetWithText(ChoiceChip, 'Món rau'));
          await tester.pumpAndSettle();
          expect(find.text('Rau muống xào tỏi'), findsOneWidget);
          expect(find.text('Trứng chiên cà chua'), findsNothing);
          expect(find.text('Món đầu tiên từ API: Trứng luộc'), findsOneWidget);
          expect(requests, 1);

          await tester.tap(find.text('Rau muống xào tỏi'));
          await tester.pumpAndSettle();
          final detail = tester.widget<RecipeDetailScreen>(
            find.byType(RecipeDetailScreen),
          );
          expect(detail.recipe.name, 'Rau muống xào tỏi');
          expect(requests, 1);
        },
        () => MockClient((_) {
          requests++;
          return response.future;
        }),
      );
    },
  );

  testWidgets('empty API list shows a message and keeps sample recipes', (
    tester,
  ) async {
    await http.runWithClient(() async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: RecipesScreen())),
      );
      await tester.pumpAndSettle();
      expect(find.text('API chưa có công thức.'), findsOneWidget);
      expect(find.text('Trứng chiên cà chua'), findsOneWidget);
    }, () => MockClient((_) async => http.Response('[]', 200)));
  });

  testWidgets('HTTP failure shows an error and keeps sample recipes', (
    tester,
  ) async {
    await http.runWithClient(() async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: RecipesScreen())),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Lỗi tải công thức:'), findsOneWidget);
      expect(find.textContaining('HTTP 503'), findsOneWidget);
      expect(find.text('Trứng chiên cà chua'), findsOneWidget);
    }, () => MockClient((_) async => http.Response('Unavailable', 503)));
  });
}
