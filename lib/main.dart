import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'providers/app_provider.dart';
import 'screens/add_transaction_screen.dart';
import 'screens/splash_screen.dart';
import 'utils/app_theme.dart';

const quickExpenseRoute = '/add-expense';

final rootNavigatorKey = GlobalKey<NavigatorState>();

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    ChangeNotifierProvider(
      create: (_) => AppProvider()..initialize(),
      child: const BudgyApp(),
    ),
  );
}

class BudgyApp extends StatefulWidget {
  const BudgyApp({super.key});

  @override
  State<BudgyApp> createState() => _BudgyAppState();
}

class _BudgyAppState extends State<BudgyApp> {
  static const _quickActions = MethodChannel('budgy/quick_actions');

  @override
  void initState() {
    super.initState();
    _quickActions.setMethodCallHandler((call) async {
      if (call.method == 'openRoute' && call.arguments == quickExpenseRoute) {
        _openQuickExpense();
      }
    });
  }

  void _openQuickExpense() {
    rootNavigatorKey.currentState?.pushNamed(quickExpenseRoute);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    return MaterialApp(
      navigatorKey: rootNavigatorKey,
      title: 'Budgy',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: app.darkMode ? ThemeMode.dark : ThemeMode.light,
      onGenerateInitialRoutes: (initialRouteName) {
        if (initialRouteName == quickExpenseRoute) {
          return [_route(const QuickExpenseScreen(), quickExpenseRoute)];
        }
        return [_route(const SplashScreen(), Navigator.defaultRouteName)];
      },
      onGenerateRoute: (settings) {
        if (settings.name == Navigator.defaultRouteName) {
          return _route(const SplashScreen(), settings.name);
        }
        if (settings.name == quickExpenseRoute) {
          return _route(const QuickExpenseScreen(), settings.name);
        }
        return null;
      },
    );
  }

  MaterialPageRoute<void> _route(Widget screen, String? name) {
    return MaterialPageRoute<void>(
      settings: RouteSettings(name: name),
      builder: (_) => screen,
    );
  }
}

class QuickExpenseScreen extends StatelessWidget {
  const QuickExpenseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    if (app.loading && app.wallets.isEmpty) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return const AddTransactionScreen(initialType: 'expense', quickEntry: true);
  }
}
