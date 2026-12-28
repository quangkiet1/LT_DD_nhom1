import 'package:material_ui/material_ui.dart';
import 'screens/home_screen.dart';
import 'screens/recipes_screen.dart';
import 'screens/login_required_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Bếp Có Sẵn',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
        useMaterial3: true,
      ),
      home: const AppShell(),
    );
  }
}

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int selectedIndex = 0;

  final titles = const [
    'Trang chủ',
    'Công thức',
    'Tủ lạnh',
    'Đi chợ',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(titles[selectedIndex])),
      body: switch (selectedIndex) {
        0 => const HomeScreen(),
        1 => const RecipesScreen(),
        2 => const LoginRequiredScreen(featureName: 'Tủ lạnh'),
        3 => const LoginRequiredScreen(featureName: 'Đi chợ'),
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