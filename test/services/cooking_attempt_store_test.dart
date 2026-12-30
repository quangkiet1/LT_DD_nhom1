import 'package:bep_co_san/models/cooking.dart';
import 'package:bep_co_san/services/cooking_attempt_store.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'cooking_test.dart' show firstId, receiptJson;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('durable attempt survives a new store and stays bound to account and trimmed recipe', () async {
    FlutterSecureStorage.setMockInitialValues({'unrelated': 'keep'});
    const store = SecureCookingAttemptStore();
    await store.save(
      'user-a',
      ' trung_luoc ',
      const CookingAttempt(requestId: firstId),
    );
    const reopened = SecureCookingAttemptStore();
    expect((await reopened.read('user-a', 'trung_luoc'))?.requestId, firstId);
    expect(await reopened.read('user-b', 'trung_luoc'), isNull);
    expect(await reopened.read('user-a', 'mon_khac'), isNull);
    await reopened.save(
      'user-a',
      'trung_luoc',
      CookingAttempt(
        requestId: firstId,
        receipt: CookingReceipt.fromJson(receiptJson(firstId)),
      ),
    );
    expect(
      (await store.read('user-a', 'trung_luoc'))?.receipt?.cookedAt,
      DateTime.utc(2026, 12, 30, 3),
    );
    expect(await const FlutterSecureStorage().read(key: 'unrelated'), 'keep');
  });
}
