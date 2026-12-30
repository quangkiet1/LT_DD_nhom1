import 'dart:async';
import 'dart:convert';

import 'package:bep_co_san/services/recipe_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  const baseUrl = String.fromEnvironment('API_BASE_URL');

  if (baseUrl.isEmpty) {
    test('missing API_BASE_URL reports configuration error before HTTP', () {
      return http.runWithClient(() async {
        await expectLater(RecipeApi().getRecipes(), throwsStateError);
      }, () => MockClient((_) async => fail('Unexpected HTTP call')));
    });
    return;
  }

  test('GET recipes decodes Vietnamese UTF-8 without a charset header', () {
    return http.runWithClient(
      () async {
        expect(await RecipeApi().getRecipes(), [
          {'id': 'dau_hu', 'name': 'Đậu hũ sốt cà chua'},
        ]);
      },
      () => MockClient((request) async {
        expect(request.method, 'GET');
        expect(
          request.url.toString(),
          'https://recipe-api.invalid/api/recipes',
        );
        return http.Response.bytes(
          utf8.encode('[{"id":"dau_hu","name":"Đậu hũ sốt cà chua"}]'),
          200,
        );
      }),
    );
  });

  test('an empty JSON list returns an empty recipe list', () {
    return http.runWithClient(() async {
      expect(await RecipeApi().getRecipes(), isEmpty);
    }, () => MockClient((_) async => http.Response('[]', 200)));
  });

  test(
    'GET detail encodes the recipe ID as one path segment and decodes UTF-8',
    () {
      return http.runWithClient(
        () async {
          final result = await RecipeApi().getRecipeById('id /?');
          expect(result?['name'], 'Trứng luộc');
        },
        () => MockClient((request) async {
          expect(request.method, 'GET');
          expect(
            request.url.toString(),
            'https://recipe-api.invalid/api/recipes/id%20%2F%3F',
          );
          return http.Response.bytes(
            utf8.encode('{"recipeId":"id /?","name":"Trứng luộc"}'),
            200,
          );
        }),
      );
    },
  );

  test('detail 404 means recipe not found', () {
    return http.runWithClient(() async {
      expect(await RecipeApi().getRecipeById('missing'), isNull);
    }, () => MockClient((_) async => http.Response('Not found', 404)));
  });

  test('detail HTTP errors include status before parsing JSON', () {
    return http.runWithClient(() async {
      await expectLater(
        RecipeApi().getRecipeById('trung_luoc'),
        throwsA(predicate((error) => error.toString().contains('HTTP 500'))),
      );
    }, () => MockClient((_) async => http.Response('Server error', 500)));
  });

  for (final body in ['[]', 'null', 'not JSON']) {
    test(
      'invalid detail response $body is not treated as a missing recipe',
      () {
        return http.runWithClient(() async {
          await expectLater(
            RecipeApi().getRecipeById('trung_luoc'),
            throwsFormatException,
          );
        }, () => MockClient((_) async => http.Response(body, 200)));
      },
    );
  }

  test('non-200 reports HTTP status before decoding an error body', () {
    return http.runWithClient(
      () async {
        await expectLater(
          RecipeApi().getRecipes(),
          throwsA(predicate((error) => error.toString().contains('HTTP 503'))),
        );
      },
      () => MockClient(
        (_) async => http.Response('<html>Unavailable</html>', 503),
      ),
    );
  });

  for (final body in ['not JSON', '{}', '[1]']) {
    test('invalid recipe response $body reports a format error', () {
      return http.runWithClient(() async {
        await expectLater(RecipeApi().getRecipes(), throwsFormatException);
      }, () => MockClient((_) async => http.Response(body, 200)));
    });
  }

  test('a stalled request times out after ten seconds', () {
    return http.runWithClient(() async {
      await expectLater(
        RecipeApi().getRecipes(),
        throwsA(
          isA<TimeoutException>().having(
            (error) => error.duration,
            'duration',
            const Duration(seconds: 10),
          ),
        ),
      );
    }, () => MockClient((_) => Completer<http.Response>().future));
  });
}
