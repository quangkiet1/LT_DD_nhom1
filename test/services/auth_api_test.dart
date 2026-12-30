import 'dart:convert';

import 'package:bep_co_san/services/auth_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const authUserJson = {
  'userId': 'user-test-id',
  'displayName': 'Người dùng thử',
  'email': 'flutter@example.test',
};
const authLoginJson = {
  'accessToken': 'fake-test-token',
  'expiresAt': '2030-01-01T00:00:00+00:00',
};

http.Response authJson(Object value, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(value)), status);

void main() {
  if (const String.fromEnvironment('API_BASE_URL').isEmpty) {
    test('auth requires the same API_BASE_URL as recipes', () async {
      await expectLater(
        AuthApi().login(email: 'a@example.test', password: 'test-password'),
        throwsStateError,
      );
    });
    return;
  }

  test('register sends exact backend fields and reads 201 public user', () {
    return http.runWithClient(
      () async {
        final user = await AuthApi().register(
          displayName: 'Người dùng thử',
          email: 'flutter@example.test',
          password: 'only-test-password',
        );
        expect(user.userId, 'user-test-id');
        expect(user.displayName, 'Người dùng thử');
      },
      () => MockClient((request) async {
        expect(request.method, 'POST');
        expect(
          request.url.toString(),
          'https://recipe-api.invalid/api/auth/register',
        );
        expect(jsonDecode(request.body), {
          'displayName': 'Người dùng thử',
          'email': 'flutter@example.test',
          'password': 'only-test-password',
        });
        return authJson(authUserJson, 201);
      }),
    );
  });

  test('login maps accessToken and expiresAt; me uses Bearer header', () {
    return http.runWithClient(
      () async {
        final result = await AuthApi().login(
          email: 'flutter@example.test',
          password: 'only-test-password',
        );
        expect(result.accessToken, 'fake-test-token');
        expect(result.expiresAt, DateTime.utc(2030));
        expect(
          (await AuthApi().me(result.accessToken)).email,
          'flutter@example.test',
        );
      },
      () => MockClient((request) async {
        if (request.url.path.endsWith('/login')) {
          expect(request.method, 'POST');
          expect(jsonDecode(request.body), {
            'email': 'flutter@example.test',
            'password': 'only-test-password',
          });
          return authJson(authLoginJson);
        }
        expect(request.method, 'GET');
        expect(request.url.path, '/api/auth/me');
        expect(request.headers['Authorization'], 'Bearer fake-test-token');
        return authJson(authUserJson);
      }),
    );
  });

  for (final status in [409, 401, 500]) {
    test(
      'HTTP $status becomes a typed auth error without response secrets',
      () {
        return http.runWithClient(
          () async {
            await expectLater(
              AuthApi().login(
                email: 'a@example.test',
                password: 'only-test-password',
              ),
              throwsA(
                isA<AuthException>()
                    .having((error) => error.statusCode, 'status', status)
                    .having(
                      (error) => error.toString(),
                      'safe message',
                      isNot(contains('private-response-value')),
                    ),
              ),
            );
          },
          () => MockClient(
            (_) async => http.Response('private-response-value', status),
          ),
        );
      },
    );
  }

  test(
    'network failure is recoverable and does not echo request credentials',
    () {
      return http.runWithClient(() async {
        await expectLater(
          AuthApi().me('fake-test-token'),
          throwsA(
            isA<AuthException>().having(
              (error) => error.statusCode,
              'status',
              isNull,
            ),
          ),
        );
      }, () => MockClient((_) async => throw http.ClientException('Offline')));
    },
  );

  test('malformed auth JSON does not expose response body in an error', () {
    return http.runWithClient(
      () async {
        await expectLater(
          AuthApi().me('fake-test-token'),
          throwsA(
            isA<FormatException>().having(
              (error) => error.toString(),
              'safe message',
              isNot(contains('private-response-value')),
            ),
          ),
        );
      },
      () =>
          MockClient((_) async => http.Response('private-response-value', 200)),
    );
  });
}
