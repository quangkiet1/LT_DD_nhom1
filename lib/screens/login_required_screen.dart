import 'package:material_ui/material_ui.dart';

class LoginRequiredScreen extends StatelessWidget {
  const LoginRequiredScreen({
    required this.featureName,
    super.key,
  });

  final String featureName;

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
            const Text(
              'Chức năng đăng nhập sẽ được kết nối ở bước tiếp theo.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}