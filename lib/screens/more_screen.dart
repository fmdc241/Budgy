import 'package:flutter/material.dart';

import 'afford_screen.dart';
import 'goals_screen.dart';
import 'reports_screen.dart';
import 'recurring_screen.dart';
import 'settings_screen.dart';
import 'wallets_screen.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final destinations = <_MoreDestination>[
      const _MoreDestination(
        title: 'Wallets',
        description: 'Balances and accounts',
        icon: Icons.account_balance_wallet_rounded,
        screen: WalletsScreen(),
      ),
      const _MoreDestination(
        title: 'Goals',
        description: 'Track your savings goals',
        icon: Icons.flag_rounded,
        screen: GoalsScreen(),
      ),
      const _MoreDestination(
        title: 'Reports',
        description: 'See spending insights',
        icon: Icons.bar_chart_rounded,
        screen: ReportsScreen(),
      ),
      const _MoreDestination(
        title: 'Recurring',
        description: 'Salary, expenses, and savings',
        icon: Icons.event_repeat_rounded,
        screen: RecurringScreen(),
      ),
      const _MoreDestination(
        title: 'Can I afford this?',
        description: 'Check before you spend',
        icon: Icons.calculate_rounded,
        screen: AffordScreen(),
      ),
      const _MoreDestination(
        title: 'Settings',
        description: 'Preferences and reminders',
        icon: Icons.settings_rounded,
        screen: SettingsScreen(),
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('More')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
        children: [
          Text(
            'Tools and settings',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 16),
          ...destinations.map(
            (destination) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 8,
                  ),
                  leading: CircleAvatar(child: Icon(destination.icon)),
                  title: Text(
                    destination.title,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text(destination.description),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(
                    context,
                  ).push(MaterialPageRoute(builder: (_) => destination.screen)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MoreDestination {
  const _MoreDestination({
    required this.title,
    required this.description,
    required this.icon,
    required this.screen,
  });

  final String title;
  final String description;
  final IconData icon;
  final Widget screen;
}
