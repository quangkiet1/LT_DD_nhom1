import 'package:material_ui/material_ui.dart';

import '../screens/auth_screen.dart';
import '../screens/login_required_screen.dart';
import '../services/auth_controller.dart';

class PersonalFeatureGate extends StatelessWidget {
  const PersonalFeatureGate({
    required this.auth,
    required this.featureName,
    required this.child,
    super.key,
  });
  final AuthController auth;
  final String featureName;
  final Widget child;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: auth,
    builder: (context, _) => switch (auth.status) {
      AuthStatus.checking => const Center(child: CircularProgressIndicator()),
      AuthStatus.guest => LoginRequiredScreen(
        featureName: featureName,
        message: auth.error,
        onLogin: () {
          Navigator.of(context).push<void>(
            MaterialPageRoute(builder: (_) => AuthScreen(auth: auth)),
          );
        },
      ),
      AuthStatus.authenticated => child,
      AuthStatus.unavailable => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                auth.error ?? 'Chưa kiểm tra được phiên đăng nhập.',
                textAlign: TextAlign.center,
              ),
              TextButton(onPressed: auth.restore, child: const Text('Thử lại')),
            ],
          ),
        ),
      ),
    },
  );
}
