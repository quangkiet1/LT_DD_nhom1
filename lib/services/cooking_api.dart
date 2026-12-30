import '../models/cooking.dart';
import 'personal_api_client.dart';

class CookingApi {
  CookingApi(this.client, {this.onConfirmed});
  final PersonalApiClient client;
  final void Function()? onConfirmed;
  Future<CookingReceipt> confirm(String recipeId, String requestId) async {
    if (!isCookingRequestId(requestId)) {
      throw const PersonalApiException('Mã xác nhận nấu không hợp lệ.');
    }
    final response = await client.request(
      'POST',
      '/api/recipes/${PersonalApiClient.segment(recipeId)}/cooked',
      body: {'requestId': requestId},
    );
    final receipt = CookingReceipt.fromJson(PersonalApiClient.object(response));
    if (receipt.requestId.toLowerCase() != requestId.toLowerCase() ||
        receipt.recipeId != recipeId.trim()) {
      throw const FormatException(
        'Máy chủ trả xác nhận không khớp lần nấu này. Hãy thử lại cùng mã.',
      );
    }
    onConfirmed?.call();
    return receipt;
  }
}
