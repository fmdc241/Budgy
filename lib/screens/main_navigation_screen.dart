import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_provider.dart';
import '../services/notification_service.dart';
import 'bills_screen.dart';
import 'budget_screen.dart';
import 'dashboard_screen.dart';
import 'more_screen.dart';
import 'transactions_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int index = 0;

  @override
  void initState() {
    super.initState();
    NotificationService.instance.selectedPayload.addListener(_openNotification);
    WidgetsBinding.instance.addPostFrameCallback((_) => _openNotification());
  }

  void _openNotification() {
    final payload = NotificationService.instance.selectedPayload.value;
    if (!mounted || payload == null) return;
    final section = payload.split(':').first;
    final target = switch (section) {
      'budget' => 2,
      'bills' || 'payments' => 3,
      'wallets' || 'goals' || 'settings' => 4,
      _ => 0,
    };
    setState(() => index = target);
    NotificationService.instance.selectedPayload.value = null;
  }

  @override
  void dispose() {
    NotificationService.instance.selectedPayload.removeListener(
      _openNotification,
    );
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    if (app.loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      body: IndexedStack(
        index: index,
        children: [
          DashboardScreen(onNavigate: _navigate),
          const TransactionsScreen(),
          const BudgetScreen(),
          const BillsScreen(),
          const MoreScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        onDestinationSelected: _navigate,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.swap_vert_rounded),
            selectedIcon: Icon(Icons.receipt_long_rounded),
            label: 'Transactions',
          ),
          NavigationDestination(
            icon: Icon(Icons.pie_chart_outline_rounded),
            selectedIcon: Icon(Icons.pie_chart_rounded),
            label: 'Budget',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_today_outlined),
            selectedIcon: Icon(Icons.calendar_month_rounded),
            label: 'Payments',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view_rounded),
            label: 'More',
          ),
        ],
      ),
    );
  }

  void _navigate(int value) => setState(() => index = value);
}
