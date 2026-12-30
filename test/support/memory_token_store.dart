import 'package:bep_co_san/services/token_store.dart';

class MemoryTokenStore implements TokenStore {
  MemoryTokenStore([this.value]);
  String? value;
  bool failWrite = false;
  bool failClear = false;
  int writes = 0;
  int deletes = 0;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> save(String token) async {
    if (failWrite) throw StateError('Storage unavailable');
    writes++;
    value = token;
  }

  @override
  Future<void> clear() async {
    if (failClear) throw StateError('Storage unavailable');
    deletes++;
    value = null;
  }
}
