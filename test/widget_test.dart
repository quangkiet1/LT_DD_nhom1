import 'package:bep_co_san/main.dart';
import 'package:bep_co_san/services/auth_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/memory_token_store.dart';

void main() {
  testWidgets('app opens the actual home screen and exposes the Recipes tab', (
    tester,
  ) async {
    final auth = AuthController(tokenStore: MemoryTokenStore());
    addTearDown(auth.dispose);
    await tester.pumpWidget(MyApp(authController: auth));
    await tester.pumpAndSettle();
    expect(find.text('Hôm nay nấu gì?'), findsOneWidget);
    expect(find.text('Công thức'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
  });
}
