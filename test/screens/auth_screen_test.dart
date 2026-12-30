import 'dart:async';

import 'package:bep_co_san/main.dart';
import 'package:bep_co_san/screens/auth_screen.dart';
import 'package:bep_co_san/services/auth_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import '../services/auth_api_test.dart'
    show authJson, authUserJson, authLoginJson;
import '../support/memory_token_store.dart';

Future<void> fillCredentials(WidgetTester tester) async {
  await tester.enterText(
    find.byKey(const ValueKey('auth.email')),
    'flutter@example.test',
  );
  await tester.enterText(
    find.byKey(const ValueKey('auth.password')),
    'only-test-password',
  );
}

Future<void> submit(WidgetTester tester) async {
  await tester.ensureVisible(find.byKey(const ValueKey('auth.submit')));
  await tester.tap(find.byKey(const ValueKey('auth.submit')));
}

void main() {
  if (const String.fromEnvironment('API_BASE_URL').isEmpty) return;

  testWidgets(
    'guest sees recipes; register returns to login; sign-in returns to refrigerator; logout clears session',
    (tester) async {
      final registration = Completer<http.Response>();
      final store = MemoryTokenStore();
      final auth = AuthController(tokenStore: store);
      addTearDown(auth.dispose);
      var registrations = 0;
      await http.runWithClient(
        () async {
          await tester.pumpWidget(MyApp(authController: auth));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Công thức'));
          await tester.pumpAndSettle();
          expect(find.text('Trứng luộc'), findsOneWidget);
          expect(auth.status, AuthStatus.guest);
          await tester.tap(find.text('Tủ lạnh'));
          await tester.pumpAndSettle();
          expect(find.text('Đăng nhập để sử dụng Tủ lạnh'), findsOneWidget);
          await tester.tap(find.widgetWithText(FilledButton, 'Đăng nhập'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Chưa có tài khoản? Đăng ký'));
          await tester.pumpAndSettle();
          await tester.enterText(
            find.byKey(const ValueKey('auth.displayName')),
            'Người dùng thử',
          );
          await fillCredentials(tester);
          await submit(tester);
          await tester.pump();
          final button = tester.widget<FilledButton>(
            find.byKey(const ValueKey('auth.submit')),
          );
          expect(button.onPressed, isNull);
          expect(registrations, 1);
          registration.complete(authJson(authUserJson, 201));
          await tester.pumpAndSettle();
          expect(
            find.text('Đăng ký thành công. Vui lòng đăng nhập.'),
            findsOneWidget,
          );
          expect(store.value, isNull);
          final password = tester.widget<TextFormField>(
            find.byKey(const ValueKey('auth.password')),
          );
          expect(password.controller?.text, isEmpty);
          await tester.enterText(
            find.byKey(const ValueKey('auth.password')),
            'only-test-password',
          );
          await submit(tester);
          await tester.pumpAndSettle();
          expect(find.byType(AuthScreen), findsNothing);
          expect(
            tester
                .widget<NavigationBar>(find.byType(NavigationBar))
                .selectedIndex,
            2,
          );
          expect(find.text('Tủ lạnh đang trống.'), findsOneWidget);
          expect(store.value, 'fake-test-token');
          await tester.tap(find.byTooltip('Đăng xuất'));
          await tester.pumpAndSettle();
          expect(store.value, isNull);
          expect(find.text('Đăng nhập để sử dụng Tủ lạnh'), findsOneWidget);
        },
        () => MockClient((request) async {
          switch (request.url.path) {
            case '/api/recipes':
              return authJson([
                {
                  'recipeId': 'trung_luoc',
                  'name': 'Trứng luộc',
                  'category': 'Món đơn giản',
                  'cookTimeMinutes': 10,
                  'servings': 1,
                },
              ]);
            case '/api/auth/register':
              registrations++;
              return registration.future;
            case '/api/auth/login':
              return authJson(authLoginJson);
            case '/api/auth/me':
              return authJson(authUserJson);
            case '/api/fridge':
              return authJson([]);
            default:
              fail('Unexpected API endpoint');
          }
        }),
      );
    },
  );

  testWidgets('login from shopping returns to the shopping tab', (
    tester,
  ) async {
    final auth = AuthController(tokenStore: MemoryTokenStore());
    addTearDown(auth.dispose);
    await http.runWithClient(
      () async {
        await tester.pumpWidget(MyApp(authController: auth));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Đi chợ'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'Đăng nhập'));
        await tester.pumpAndSettle();
        await fillCredentials(tester);
        await submit(tester);
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<NavigationBar>(find.byType(NavigationBar))
              .selectedIndex,
          3,
        );
        expect(find.text('Danh sách đi chợ đang trống.'), findsOneWidget);
      },
      () => MockClient(
        (request) async => request.url.path.endsWith('/login')
            ? authJson(authLoginJson)
            : request.url.path == '/api/shopping'
            ? authJson([])
            : authJson(authUserJson),
      ),
    );
  });

  testWidgets('duplicate email shows a recoverable error and unlocks submit', (
    tester,
  ) async {
    final auth = AuthController(tokenStore: MemoryTokenStore());
    addTearDown(auth.dispose);
    await http.runWithClient(() async {
      await tester.pumpWidget(MaterialApp(home: AuthScreen(auth: auth)));
      await tester.tap(find.text('Chưa có tài khoản? Đăng ký'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('auth.displayName')),
        'Người dùng thử',
      );
      await fillCredentials(tester);
      await submit(tester);
      await tester.pumpAndSettle();
      expect(find.text('Email đã được sử dụng.'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(find.byKey(const ValueKey('auth.submit')))
            .onPressed,
        isNotNull,
      );
    }, () => MockClient((_) async => http.Response('', 409)));
  });

  for (final offline in [false, true]) {
    testWidgets(
      'login ${offline ? 'offline' : 'invalid credentials'} displays an error and retains no password in storage',
      (tester) async {
        final store = MemoryTokenStore();
        final auth = AuthController(tokenStore: store);
        addTearDown(auth.dispose);
        await http.runWithClient(
          () async {
            await tester.pumpWidget(MaterialApp(home: AuthScreen(auth: auth)));
            await fillCredentials(tester);
            await submit(tester);
            await tester.pumpAndSettle();
            expect(
              find.text(
                offline
                    ? 'Không kết nối được máy chủ. Kiểm tra mạng rồi thử lại.'
                    : 'Email hoặc mật khẩu không đúng.',
              ),
              findsOneWidget,
            );
            expect(store.value, isNull);
            expect(store.writes, 0);
          },
          () => MockClient((_) async {
            if (offline) throw http.ClientException('Offline');
            return http.Response('', 401);
          }),
        );
      },
    );
  }

  testWidgets(
    'offline restoration blocks private tab, retains token and retries me',
    (tester) async {
      final store = MemoryTokenStore('fake-test-token');
      final auth = AuthController(tokenStore: store);
      addTearDown(auth.dispose);
      var requests = 0;
      await http.runWithClient(
        () async {
          await tester.pumpWidget(MyApp(authController: auth));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Đi chợ'));
          await tester.pumpAndSettle();
          expect(find.text('Thử lại'), findsOneWidget);
          expect(store.value, 'fake-test-token');
          expect(find.text('Danh sách đi chợ đang trống.'), findsNothing);
          await tester.tap(find.text('Thử lại'));
          await tester.pumpAndSettle();
          expect(auth.status, AuthStatus.authenticated);
          expect(store.deletes, 0);
          expect(requests, 2);
        },
        () => MockClient((request) async {
          if (request.url.path == '/api/shopping') return authJson([]);
          if (++requests == 1) throw http.ClientException('Offline');
          return authJson(authUserJson);
        }),
      );
    },
  );
}
