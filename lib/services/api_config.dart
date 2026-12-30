class ApiConfig {
  static const baseUrl = String.fromEnvironment('API_BASE_URL');
  static const timeout = Duration(seconds: 10);

  static Uri uri(String path) {
    if (baseUrl.trim().isEmpty) {
      throw StateError(
        'Thiếu API_BASE_URL. Chạy app với --dart-define=API_BASE_URL=<URL gốc '
        'của API đã mở được trên điện thoại>.',
      );
    }
    final base = Uri.tryParse(baseUrl.trim());
    if (base == null ||
        !base.hasAuthority ||
        base.host.isEmpty ||
        (base.scheme != 'http' && base.scheme != 'https')) {
      throw ArgumentError(
        'API_BASE_URL phải là URL http:// hoặc https:// đầy đủ.',
      );
    }
    return base.resolve(path);
  }
}
