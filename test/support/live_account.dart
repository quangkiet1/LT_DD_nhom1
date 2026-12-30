import 'dart:math';

import 'package:bep_co_san/services/auth_api.dart';
import 'package:bep_co_san/services/auth_controller.dart';
import 'package:bep_co_san/services/personal_services.dart';

import 'memory_token_store.dart';

class LiveAccount {
  LiveAccount._(this.auth, this.services);
  final AuthController auth;
  final PersonalServices services;

  static Future<LiveAccount> create(String stage) async {
    final random = Random.secure();
    final suffix =
        '${DateTime.now().microsecondsSinceEpoch}${random.nextInt(1 << 30)}';
    final email = 'flutter.$stage.$suffix@example.test';
    // Test-only credentials remain in memory; never emit them or real tokens.
    final password =
        'TestA9${List.generate(32, (_) => random.nextInt(16).toRadixString(16)).join()}';
    await AuthApi().register(
      displayName: 'Flutter $stage API check',
      email: email,
      password: password,
    );
    final auth = AuthController(tokenStore: MemoryTokenStore());
    await auth.signIn(email: email, password: password);
    return LiveAccount._(auth, PersonalServices(auth));
  }

  Future<void> close() async {
    await auth.signOut();
    services.dispose();
    auth.dispose();
  }
}
