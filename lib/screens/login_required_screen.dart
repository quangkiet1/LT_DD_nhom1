import 'package:material_ui/material_ui.dart';

class LoginRequiredScreen extends StatelessWidget {
  const LoginRequiredScreen({
    required this.featureName,
    required this.onLogin,
    this.message,
    super.key,
  });

  final String featureName;
  final VoidCallback onLogin;
  final String? message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock_outline, size: 64),
            const SizedBox(height: 16),
            Text(
              'Đăng nhập để sử dụng $featureName',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              message ?? 'Bạn cần đăng nhập để tiếp tục.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: onLogin, child: const Text('Đăng nhập')),
          ],
        ),
      ),
    );
  }
}
