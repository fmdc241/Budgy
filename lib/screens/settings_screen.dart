import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_provider.dart';
import 'audit_history_screen.dart';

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
          const Card(
            child: ListTile(
              leading: CircleAvatar(child: Icon(Icons.savings_rounded)),
              title: Text(
                'Budgy',
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
              subtitle: Text('Philippine Peso · Offline data'),
            ),
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            value: app.darkMode,
            onChanged: app.setDarkMode,
            title: const Text('Dark mode'),
            secondary: const Icon(Icons.dark_mode_rounded),
          ),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  value: app.notificationsEnabled,
                  onChanged: (value) => _toggleNotifications(context, value),
                  title: const Text('Notifications'),
                  subtitle: const Text(
                    'Private reminders generated on this device.',
                  ),
                  secondary: const Icon(Icons.notifications_active_rounded),
                ),
                if (app.notificationsEnabled) ...[
                  const Divider(height: 1),
                  SwitchListTile(
                    value: app.billAdvanceEnabled,
                    onChanged: (value) =>
                        app.updateNotificationPreferences(billAdvance: value),
                    title: const Text('Bill due soon'),
                    subtitle: Text(
                      '${app.billAdvanceDays} days before the due date',
                    ),
                  ),
                  ListTile(
                    enabled: app.billAdvanceEnabled,
                    title: const Text('Advance notice'),
                    trailing: DropdownButton<int>(
                      value: app.billAdvanceDays,
                      items: const [1, 3, 7]
                          .map(
                            (days) => DropdownMenuItem(
                              value: days,
                              child: Text('$days days'),
                            ),
                          )
                          .toList(),
                      onChanged: app.billAdvanceEnabled
                          ? (value) {
                              if (value != null) {
                                app.updateNotificationPreferences(
                                  advanceDays: value,
                                );
                              }
                            }
                          : null,
                    ),
                  ),
                  SwitchListTile(
                    value: app.billDueEnabled,
                    onChanged: (value) =>
                        app.updateNotificationPreferences(billDue: value),
                    title: const Text('Bill due today'),
                  ),
                  SwitchListTile(
                    value: app.billOverdueEnabled,
                    onChanged: (value) =>
                        app.updateNotificationPreferences(billOverdue: value),
                    title: const Text('Overdue bill follow-up'),
                    subtitle: const Text(
                      'One day after the due date if still recorded as unpaid',
                    ),
                  ),
                  SwitchListTile(
                    value: app.budgetAlertsEnabled,
                    onChanged: (value) =>
                        app.updateNotificationPreferences(budgetAlerts: value),
                    title: const Text('Budget warnings'),
                    subtitle: const Text('Alert at 80% and 100% of a budget'),
                  ),
                  SwitchListTile(
                    value: app.lowBalanceEnabled,
                    onChanged: (value) =>
                        app.updateNotificationPreferences(lowBalance: value),
                    title: const Text('Low available balance'),
                    subtitle: Text(
                      'Alert below PHP ${app.lowBalanceThreshold.toStringAsFixed(0)}',
                    ),
                  ),
                  ListTile(
                    enabled: app.lowBalanceEnabled,
                    title: const Text('Low-balance threshold'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: app.lowBalanceEnabled
                        ? () => _setThreshold(context, app)
                        : null,
                  ),
                  SwitchListTile(
                    value: app.savingsReminderEnabled,
                    onChanged: (value) => app.updateNotificationPreferences(
                      savingsReminder: value,
                    ),
                    title: const Text('Weekly savings reminder'),
                    subtitle: const Text('Every Sunday for incomplete goals'),
                  ),
                  ListTile(
                    title: const Text('Reminder time'),
                    subtitle: Text(
                      TimeOfDay(
                        hour: app.notificationHour,
                        minute: app.notificationMinute,
                      ).format(context),
                    ),
                    trailing: const Icon(Icons.schedule_rounded),
                    onTap: () => _setReminderTime(context, app),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    child: SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          await context
                              .read<AppProvider>()
                              .sendTestNotification();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Test notification sent.'),
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.send_rounded),
                        label: const Text('Send test notification'),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Card(
            child: Column(
              children: [
                const ListTile(
                  leading: Icon(Icons.shield_rounded),
                  title: Text('Data and safety'),
                  subtitle: Text('Backups, restore, and activity history'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.backup_rounded),
                  title: const Text('Export full backup'),
                  subtitle: const Text('JSON backup that can be restored'),
                  onTap: () => _exportBackup(context),
                ),
                ListTile(
                  leading: const Icon(Icons.table_view_rounded),
                  title: const Text('Export transactions CSV'),
                  subtitle: const Text('Open your history in a spreadsheet'),
                  onTap: () => _exportCsv(context),
                ),
                ListTile(
                  leading: const Icon(Icons.restore_rounded),
                  title: const Text('Restore backup'),
                  subtitle: const Text(
                    'Replaces current data after confirmation',
                  ),
                  onTap: () => _restoreBackup(context),
                ),
                ListTile(
                  leading: const Icon(Icons.history_rounded),
                  title: const Text('Activity history'),
                  subtitle: const Text('Review changes and undo transactions'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const AuditHistoryScreen(),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const ListTile(
            leading: Icon(Icons.info_rounded),
            title: Text('About Budgy'),
            subtitle: Text('Version 1.4.0'),
          ),
          const SizedBox(height: 8),
          FilledButton.tonalIcon(
            onPressed: () => _resetData(context),
            icon: const Icon(Icons.delete_forever_rounded),
            label: const Text('Reset data'),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleNotifications(BuildContext context, bool value) async {
    if (value) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Enable helpful reminders?'),
          content: const Text(
            'Budgy will ask for notification permission for bills, budgets, balances, and savings goals. Your financial data stays on this device.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Not now'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Continue'),
            ),
          ],
        ),
      );
      if (proceed != true || !context.mounted) return;
    }
    final enabled = await context.read<AppProvider>().setNotificationsEnabled(
      value,
    );
    if (!enabled && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Notification permission was not granted. Enable it in device settings.',
          ),
        ),
      );
    }
  }

  Future<void> _setReminderTime(BuildContext context, AppProvider app) async {
    final selected = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: app.notificationHour,
        minute: app.notificationMinute,
      ),
    );
    if (selected != null) {
      await app.updateNotificationPreferences(
        hour: selected.hour,
        minute: selected.minute,
      );
    }
  }

  Future<void> _setThreshold(BuildContext context, AppProvider app) async {
    final controller = TextEditingController(
      text: app.lowBalanceThreshold.toStringAsFixed(0),
    );
    final value = await showDialog<double>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Low-balance threshold'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(prefixText: 'PHP '),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final parsed = double.tryParse(controller.text);
              Navigator.pop(
                context,
                parsed != null && parsed >= 0 ? parsed : null,
              );
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (value != null) {
      await app.updateNotificationPreferences(balanceThreshold: value);
    }
  }

  Future<void> _resetData(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Reset data?'),
        content: const Text(
          'This will delete your transactions, budgets, goals, bills, and wallets.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reset data'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await context.read<AppProvider>().resetAll();
    }
  }

  Future<void> _exportBackup(BuildContext context) async {
    final saved = await context.read<AppProvider>().exportBackup();
    if (context.mounted && saved) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Backup saved.')));
    }
  }

  Future<void> _exportCsv(BuildContext context) async {
    final saved = await context.read<AppProvider>().exportTransactionsCsv();
    if (context.mounted && saved) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Transaction CSV saved.')));
    }
  }

  Future<void> _restoreBackup(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Restore a backup?'),
        content: const Text(
          'The selected backup will replace current Budgy data. An automatic safety backup is created first.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Choose backup'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      final restored = await context.read<AppProvider>().restoreBackup();
      if (context.mounted && restored) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Backup restored successfully.')),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Restore failed: $error')));
      }
    }
  }
}
