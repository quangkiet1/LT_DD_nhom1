String _requiredString(Map<String, dynamic> json, String field) {
  final value = json[field];
  if (value is! String || value.isEmpty) {
    throw FormatException('Phản hồi xác thực thiếu trường $field hợp lệ.');
  }
  return value;
}

class AuthUser {
  const AuthUser({
    required this.userId,
    required this.displayName,
    required this.email,
  });
  final String userId;
  final String displayName;
  final String email;

  factory AuthUser.fromJson(Map<String, dynamic> json) => AuthUser(
    userId: _requiredString(json, 'userId'),
    displayName: _requiredString(json, 'displayName'),
    email: _requiredString(json, 'email'),
  );
}

class AuthLoginResponse {
  const AuthLoginResponse({required this.accessToken, required this.expiresAt});
  final String accessToken;
  final DateTime expiresAt;

  factory AuthLoginResponse.fromJson(Map<String, dynamic> json) {
    final expiresAt = DateTime.tryParse(_requiredString(json, 'expiresAt'));
    if (expiresAt == null) {
      throw const FormatException('Thời hạn phiên đăng nhập không hợp lệ.');
    }
    return AuthLoginResponse(
      accessToken: _requiredString(json, 'accessToken'),
      expiresAt: expiresAt,
    );
  }
}
