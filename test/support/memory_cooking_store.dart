import 'package:bep_co_san/models/cooking.dart';
import 'package:bep_co_san/services/cooking_attempt_store.dart';

class MemoryCookingStore implements CookingAttemptStore {
  final records = <String, CookingAttempt>{};
  bool failRead = false;
  bool failWrite = false;
  @override
  Future<CookingAttempt?> read(String userId, String recipeId) async {
    if (failRead) throw StateError('storage unavailable');
    return records['$userId/$recipeId'];
  }

  @override
  Future<void> save(
    String userId,
    String recipeId,
    CookingAttempt attempt,
  ) async {
    if (failWrite) throw StateError('storage unavailable');
    records['$userId/$recipeId'] = attempt;
  }
}
