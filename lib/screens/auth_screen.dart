import 'package:material_ui/material_ui.dart';

import '../services/auth_api.dart';
import '../services/auth_controller.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({required this.auth, super.key});
  final AuthController auth;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _registering = false;
  bool _busy = false;
  String? _error;
  String? _notice;

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    try {
      if (_registering) {
        await widget.auth.register(
          displayName: _name.text,
          email: _email.text,
          password: _password.text,
        );
        if (!mounted) return;
        _password.clear();
        _name.clear();
        setState(() {
          _registering = false;
          _notice = 'Đăng ký thành công. Vui lòng đăng nhập.';
        });
      } else {
        await widget.auth.signIn(email: _email.text, password: _password.text);
        _password.clear();
        if (mounted) Navigator.of(context).pop();
      }
    } on AuthException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on FormatException {
      if (mounted) {
        setState(
          () => _error = 'Phản hồi xác thực không hợp lệ. Vui lòng thử lại.',
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Không hoàn tất được xác thực. Kiểm tra API_BASE_URL rồi thử lại.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _password.clear();
    _password.dispose();
    _email.dispose();
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: AppBar(title: Text(_registering ? 'Đăng ký' : 'Đăng nhập')),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_registering) ...[
                    TextFormField(
                      key: const ValueKey('auth.displayName'),
                      controller: _name,
                      enabled: !_busy,
                      decoration: const InputDecoration(
                        labelText: 'Tên hiển thị',
                      ),
                      textInputAction: TextInputAction.next,
                      validator: (value) =>
                          value == null ||
                              value.trim().isEmpty ||
                              value.trim().length > 100
                          ? 'Tên hiển thị phải có từ 1 đến 100 ký tự.'
                          : null,
                    ),
                    const SizedBox(height: 16),
                  ],
                  TextFormField(
                    key: const ValueKey('auth.email'),
                    controller: _email,
                    enabled: !_busy,
                    autocorrect: false,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(labelText: 'Email'),
                    validator: (value) {
                      final email = value?.trim() ?? '';
                      return email.isEmpty ||
                              !email.contains('@') ||
                              email.length > 254
                          ? 'Vui lòng nhập email hợp lệ.'
                          : null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    key: const ValueKey('auth.password'),
                    controller: _password,
                    enabled: !_busy,
                    obscureText: true,
                    autocorrect: false,
                    enableSuggestions: false,
                    textInputAction: TextInputAction.done,
                    decoration: const InputDecoration(labelText: 'Mật khẩu'),
                    onFieldSubmitted: (_) {
                      _submit();
                    },
                    validator: (value) {
                      final length = value?.length ?? 0;
                      if (length == 0) return 'Vui lòng nhập mật khẩu.';
                      if (length > 128 || (_registering && length < 8)) {
                        return 'Mật khẩu đăng ký phải có từ 8 đến 128 ký tự.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),
                  if (_notice != null) ...[
                    Text(_notice!),
                    const SizedBox(height: 12),
                  ],
                  if (_error != null) ...[
                    Text(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  FilledButton(
                    key: const ValueKey('auth.submit'),
                    onPressed: _busy ? null : _submit,
                    child: _busy
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(_registering ? 'Đăng ký' : 'Đăng nhập'),
                  ),
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () {
                            _password.clear();
                            setState(() {
                              _registering = !_registering;
                              _error = null;
                              _notice = null;
                            });
                          },
                    child: Text(
                      _registering
                          ? 'Đã có tài khoản? Đăng nhập'
                          : 'Chưa có tài khoản? Đăng ký',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
