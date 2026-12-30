import 'package:flutter/foundation.dart';

import '../models/auth_user.dart';
import 'auth_api.dart';
import 'token_store.dart';

enum AuthStatus { checking, guest, authenticated, unavailable }

class AuthController extends ChangeNotifier {
  AuthController({AuthApi? api, TokenStore? tokenStore})
    : _api = api ?? AuthApi(),
      _store = tokenStore ?? const SecureTokenStore();

  final AuthApi _api;
  final TokenStore _store;
  AuthStatus _status = AuthStatus.checking;
  AuthUser? _user;
  String? _error;
  int _operation = 0;
  bool _disposed = false;

  AuthStatus get status => _status;
  AuthUser? get user => _user;
  String? get error => _error;
  bool _current(int operation) => !_disposed && operation == _operation;
  void _emit() {
    if (!_disposed) notifyListeners();
  }

  Future<void> restore() async {
    final operation = ++_operation;
    _status = AuthStatus.checking;
    _user = null;
    _error = null;
    _emit();
    try {
      final token = await _store.read();
      if (!_current(operation)) return;
      if (token == null || token.isEmpty) {
        _status = AuthStatus.guest;
        _emit();
      } else {
        await _verify(token, operation);
      }
    } catch (_) {
      if (_current(operation)) {
        _unavailable(
          'Không đọc được phiên đăng nhập an toàn. Vui lòng thử lại.',
        );
      }
    }
  }

  Future<AuthUser> register({
    required String displayName,
    required String email,
    required String password,
  }) =>
      _api.register(displayName: displayName, email: email, password: password);

  /// Uses the existing secure session without exposing tokens to widgets/logs.
  Future<T> withToken<T>(Future<T> Function(String token) action) async {
    final operation = _operation;
    if (_status != AuthStatus.authenticated) {
      throw const AuthException(
        'Vui lòng đăng nhập để tiếp tục.',
        statusCode: 401,
      );
    }
    final token = await _store.read();
    if (!_current(operation) || token == null || token.isEmpty) {
      if (_current(operation)) await signOut();
      throw const AuthException(
        'Phiên đăng nhập không còn hợp lệ.',
        statusCode: 401,
      );
    }
    try {
      return await action(token);
    } on AuthException catch (error) {
      if (error.statusCode == 401 && _current(operation)) await signOut();
      rethrow;
    }
  }

  Future<void> signIn({required String email, required String password}) async {
    final operation = ++_operation;
    final credentials = await _api.login(email: email, password: password);
    if (!_current(operation)) return;
    try {
      await _store.save(credentials.accessToken);
    } catch (_) {
      if (_current(operation)) {
        _status = AuthStatus.guest;
        _emit();
      }
      throw const AuthException(
        'Không lưu được phiên đăng nhập an toàn. Vui lòng thử lại.',
      );
    }
    if (!_current(operation)) return;
    _status = AuthStatus.checking;
    _user = null;
    _error = null;
    _emit();
    await _verify(credentials.accessToken, operation);
    if (_current(operation) && _status == AuthStatus.guest) {
      throw const AuthException(
        'Phiên đăng nhập không hợp lệ. Vui lòng đăng nhập lại.',
        statusCode: 401,
      );
    }
  }

  Future<void> _verify(String token, int operation) async {
    try {
      final user = await _api.me(token);
      if (!_current(operation)) return;
      _user = user;
      _status = AuthStatus.authenticated;
      _error = null;
      _emit();
    } on AuthException catch (error) {
      if (!_current(operation)) return;
      if (error.statusCode == 401) {
        try {
          await _store.clear();
          if (!_current(operation)) return;
          _user = null;
          _status = AuthStatus.guest;
          _error = error.message;
          _emit();
        } catch (_) {
          if (_current(operation)) {
            _unavailable('Không xóa được phiên hết hạn. Vui lòng thử lại.');
          }
        }
      } else {
        _unavailable(error.message);
      }
    } catch (_) {
      if (_current(operation)) {
        _unavailable('Không kiểm tra được thông tin phiên. Vui lòng thử lại.');
      }
    }
  }

  void _unavailable(String message) {
    _user = null;
    _status = AuthStatus.unavailable;
    _error = message;
    _emit();
  }

  Future<void> signOut() async {
    final operation = ++_operation;
    try {
      await _store.clear();
    } catch (_) {
      if (_current(operation)) {
        _unavailable(
          'Chưa xóa được phiên đăng nhập. Vui lòng thử đăng xuất lại.',
        );
      }
      throw const AuthException(
        'Chưa xóa được phiên đăng nhập. Vui lòng thử lại.',
      );
    }
    if (!_current(operation)) return;
    _user = null;
    _status = AuthStatus.guest;
    _error = null;
    _emit();
  }

  @override
  void dispose() {
    _disposed = true;
    _operation++;
    super.dispose();
  }
}
