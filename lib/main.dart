import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'screens/auth_screen.dart';
import 'screens/home_screen.dart';
import 'screens/recipes_screen.dart';
import 'screens/fridge_screen.dart';
import 'screens/shopping_screen.dart';
import 'services/auth_api.dart';
import 'services/auth_controller.dart';
import 'services/personal_services.dart';
import 'widgets/personal_feature_gate.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.authController});
  final AuthController? authController;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Bếp Có Sẵn',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
        useMaterial3: true,
      ),
      home: AppShell(authController: authController),
    );
  }
}

class AppShell extends StatefulWidget {
  const AppShell({super.key, this.authController});
  final AuthController? authController;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int selectedIndex = 0;
  late final AuthController _auth;
  late final bool _ownsAuth;
  late final PersonalServices _personal;
  bool _loggingOut = false;

  @override
  void initState() {
    super.initState();
    _ownsAuth = widget.authController == null;
    _auth = widget.authController ?? AuthController();
    _personal = PersonalServices(_auth);
    _auth.addListener(_sessionChanged);
    unawaited(_auth.restore());
  }

  void _sessionChanged() {
    if (mounted) setState(() {});
  }

  void _openAuth() {
    Navigator.of(context)
        .push<void>(MaterialPageRoute(builder: (_) => AuthScreen(auth: _auth)));
  }

  Future<void> _signOut() async {
    if (_loggingOut) return;
    setState(() => _loggingOut = true);
    try {
      await _auth.signOut();
    } on AuthException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) setState(() => _loggingOut = false);
    }
  }

  Widget _privateTab(String featureName, Widget child) =>
      PersonalFeatureGate(auth: _auth, featureName: featureName, child: child);

  @override
  void dispose() {
    _auth.removeListener(_sessionChanged);
    _personal.dispose();
    if (_ownsAuth) _auth.dispose();
    super.dispose();
  }

  final titles = const ['Trang chủ', 'Công thức', 'Tủ lạnh', 'Đi chợ'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(titles[selectedIndex]),
        actions: [
          if (_auth.status == AuthStatus.guest)
            TextButton(onPressed: _openAuth, child: const Text('Đăng nhập')),
          if (_auth.status == AuthStatus.authenticated ||
              _auth.status == AuthStatus.unavailable)
            IconButton(
              tooltip: 'Đăng xuất',
              onPressed: _loggingOut ? null : _signOut,
              icon: const Icon(Icons.logout),
            ),
        ],
      ),
      body: switch (selectedIndex) {
        0 => const HomeScreen(),
        1 => RecipesScreen(personal: _personal),
        2 => _privateTab(
          'Tủ lạnh',
          FridgeScreen(
            repository: _personal.fridge,
            changes: _personal.changes,
          ),
        ),
        3 => _privateTab(
          'Đi chợ',
          ShoppingScreen(
            repository: _personal.shopping,
            changes: _personal.changes,
          ),
        ),
        _ => const SizedBox.shrink(),
      },
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (index) {
          setState(() {
            selectedIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            label: 'Trang chủ',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            label: 'Công thức',
          ),
          NavigationDestination(
            icon: Icon(Icons.kitchen_outlined),
            label: 'Tủ lạnh',
          ),
          NavigationDestination(
            icon: Icon(Icons.shopping_basket_outlined),
            label: 'Đi chợ',
          ),
        ],
      ),
    );
  }
}
