import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_provider.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Card(
            child: ListTile(
              leading: const CircleAvatar(child: Icon(Icons.savings_rounded)),
              title: const Text('Budgy', style: TextStyle(fontWeight: FontWeight.w900)),
              subtitle: const Text('Philippine Peso · Offline data'),
            ),
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            value: app.darkMode,
            onChanged: app.setDarkMode,
            title: const Text('Dark mode'),
            secondary: const Icon(Icons.dark_mode_rounded),
          ),
          ListTile(
            leading: const Icon(Icons.storage_rounded),
            title: const Text('Data storage'),
            subtitle: const Text('Your data is saved on this device.'),
          ),
          ListTile(
            leading: const Icon(Icons.info_rounded),
            title: const Text('About Budgy'),
            subtitle: const Text('Version 1.0.0'),
          ),
          const SizedBox(height: 8),
          FilledButton.tonalIcon(
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (_) => AlertDialog(
                  title: const Text('Reset data?'),
                  content: const Text('This will delete your transactions, budgets, goals, and wallets.'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                    FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Reset data')),
                  ],
                ),
              );
              if (ok == true && context.mounted) await context.read<AppProvider>().resetAll();
            },
            icon: const Icon(Icons.delete_forever_rounded),
            label: const Text('Reset data'),
          ),
        ],
      ),
    );
  }
}
