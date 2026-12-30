import 'package:bep_co_san/services/token_store.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'secure store persists token and logout removes only the session key',
    () async {
      FlutterSecureStorage.setMockInitialValues({'unrelated': 'keep'});
      const store = SecureTokenStore();
      await store.save('fake-test-token');
      expect(await store.read(), 'fake-test-token');
      await store.clear();
      expect(await store.read(), isNull);
      expect(await const FlutterSecureStorage().read(key: 'unrelated'), 'keep');
    },
  );
}
