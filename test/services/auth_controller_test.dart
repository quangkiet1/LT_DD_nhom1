import 'dart:async';

import 'package:bep_co_san/services/auth_api.dart';
import 'package:bep_co_san/services/auth_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../support/memory_token_store.dart';
import 'auth_api_test.dart' show authJson, authUserJson, authLoginJson;

void main() {
  if (const String.fromEnvironment('API_BASE_URL').isEmpty) return;

  test('no stored token restores guest without an HTTP call', () {
    return http.runWithClient(() async {
      final auth = AuthController(tokenStore: MemoryTokenStore());
      addTearDown(auth.dispose);
      await auth.restore();
      expect(auth.status, AuthStatus.guest);
    }, () => MockClient((_) async => fail('Unexpected HTTP call')));
  });

  test('valid stored token restores identity through me', () {
    return http.runWithClient(
      () async {
        final auth = AuthController(
          tokenStore: MemoryTokenStore('fake-test-token'),
        );
        addTearDown(auth.dispose);
        await auth.restore();
        expect(auth.status, AuthStatus.authenticated);
        expect(auth.user?.displayName, 'Người dùng thử');
      },
      () => MockClient((request) async {
        expect(request.headers['Authorization'], 'Bearer fake-test-token');
        return authJson(authUserJson);
      }),
    );
  });

  test('me 401 clears the stored session', () {
    return http.runWithClient(() async {
      final store = MemoryTokenStore('expired-test-token');
      final auth = AuthController(tokenStore: store);
      addTearDown(auth.dispose);
      await auth.restore();
      expect(auth.status, AuthStatus.guest);
      expect(auth.user, isNull);
      expect(store.value, isNull);
      expect(store.deletes, 1);
    }, () => MockClient((_) async => http.Response('', 401)));
  });

  for (final offline in [true, false]) {
    test(
      '${offline ? 'offline' : 'server 500'} keeps token and retry restores session',
      () {
        var calls = 0;
        return http.runWithClient(
          () async {
            final store = MemoryTokenStore('fake-test-token');
            final auth = AuthController(tokenStore: store);
            addTearDown(auth.dispose);
            await auth.restore();
            expect(auth.status, AuthStatus.unavailable);
            expect(store.value, 'fake-test-token');
            expect(store.deletes, 0);
            await auth.restore();
            expect(auth.status, AuthStatus.authenticated);
          },
          () => MockClient((_) async {
            if (++calls == 1) {
              if (offline) throw http.ClientException('Offline');
              return http.Response('', 500);
            }
            return authJson(authUserJson);
          }),
        );
      },
    );
  }

  test(
    'login persists only token, restart validates me, logout deletes token',
    () {
      return http.runWithClient(
        () async {
          final store = MemoryTokenStore();
          final first = AuthController(tokenStore: store);
          final reopened = AuthController(tokenStore: store);
          addTearDown(first.dispose);
          addTearDown(reopened.dispose);
          await first.signIn(
            email: 'flutter@example.test',
            password: 'only-test-password',
          );
          expect(first.status, AuthStatus.authenticated);
          expect(store.value, 'fake-test-token');
          expect(store.writes, 1);
          await reopened.restore();
          expect(reopened.status, AuthStatus.authenticated);
          await reopened.signOut();
          expect(reopened.status, AuthStatus.guest);
          expect(store.value, isNull);
        },
        () => MockClient(
          (request) async => request.url.path.endsWith('/login')
              ? authJson(authLoginJson)
              : authJson(authUserJson),
        ),
      );
    },
  );

  test('failed secure write does not create an authenticated session', () {
    return http.runWithClient(() async {
      final store = MemoryTokenStore()..failWrite = true;
      final auth = AuthController(tokenStore: store);
      addTearDown(auth.dispose);
      await expectLater(
        auth.signIn(
          email: 'flutter@example.test',
          password: 'only-test-password',
        ),
        throwsA(isA<AuthException>()),
      );
      expect(auth.status, isNot(AuthStatus.authenticated));
      expect(store.value, isNull);
    }, () => MockClient((_) async => authJson(authLoginJson)));
  });

  test('logout cannot claim success if secure deletion fails', () {
    return http.runWithClient(() async {
      final store = MemoryTokenStore('fake-test-token')..failClear = true;
      final auth = AuthController(tokenStore: store);
      addTearDown(auth.dispose);
      await auth.restore();
      await expectLater(auth.signOut(), throwsA(isA<AuthException>()));
      expect(auth.status, AuthStatus.unavailable);
      expect(store.value, 'fake-test-token');
    }, () => MockClient((_) async => authJson(authUserJson)));
  });

  test('late me response cannot resurrect a logged-out session', () {
    final pending = Completer<http.Response>();
    final requested = Completer<void>();
    return http.runWithClient(
      () async {
        final store = MemoryTokenStore('fake-test-token');
        final auth = AuthController(tokenStore: store);
        addTearDown(auth.dispose);
        final restoring = auth.restore();
        await requested.future;
        await auth.signOut();
        pending.complete(authJson(authUserJson));
        await restoring;
        expect(auth.status, AuthStatus.guest);
        expect(store.value, isNull);
      },
      () => MockClient((_) {
        requested.complete();
        return pending.future;
      }),
    );
  });
}
