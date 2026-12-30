bool isCookingRequestId(String value) =>
    RegExp(r'^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$')
        .hasMatch(value) &&
    value != '00000000-0000-0000-0000-000000000000';

class CookingReceipt {
  const CookingReceipt({
    required this.requestId,
    required this.recipeId,
    required this.cookedAt,
    required this.isReplay,
  });
  final String requestId;
  final String recipeId;
  final DateTime cookedAt;
  final bool isReplay;

  factory CookingReceipt.fromJson(Map<String, dynamic> json) {
    final id = json['requestId'];
    final recipe = json['recipeId'];
    final date = json['cookedAt'];
    final replay = json['isReplay'];
    if (id is! String ||
        !isCookingRequestId(id) ||
        recipe is! String ||
        recipe.isEmpty ||
        date is! String ||
        DateTime.tryParse(date) == null ||
        replay is! bool) {
      throw const FormatException('Phản hồi xác nhận nấu không hợp lệ.');
    }
    return CookingReceipt(
      requestId: id,
      recipeId: recipe,
      cookedAt: DateTime.parse(date).toUtc(),
      isReplay: replay,
    );
  }

  Map<String, dynamic> toJson() => {
    'requestId': requestId,
    'recipeId': recipeId,
    'cookedAt': cookedAt.toUtc().toIso8601String(),
    'isReplay': isReplay,
  };
}

class CookingAttempt {
  const CookingAttempt({required this.requestId, this.receipt});
  final String requestId;
  final CookingReceipt? receipt;
  Map<String, dynamic> toJson() => {
    'requestId': requestId,
    'receipt': receipt?.toJson(),
  };
  factory CookingAttempt.fromJson(Map<String, dynamic> json) {
    final id = json['requestId'];
    if (id is! String || !isCookingRequestId(id)) {
      throw const FormatException('Không đọc được mã xác nhận nấu đã lưu.');
    }
    final data = json['receipt'];
    final receipt = data == null
        ? null
        : CookingReceipt.fromJson(data as Map<String, dynamic>);
    if (receipt != null && receipt.requestId != id) {
      throw const FormatException('Mã xác nhận nấu đã lưu không khớp.');
    }
    return CookingAttempt(requestId: id, receipt: receipt);
  }
}
