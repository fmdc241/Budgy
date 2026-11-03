import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/recurring_rule.dart';
import '../models/wallet_model.dart';
import '../providers/app_provider.dart';
import '../utils/constants.dart';
import '../utils/currency_formatter.dart';
import '../utils/date_formatter.dart';
import '../widgets/empty_state.dart';

class RecurringScreen extends StatelessWidget {
  const RecurringScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final rules = context.watch<AppProvider>().recurringRules;
    return Scaffold(
      appBar: AppBar(title: const Text('Recurring transactions')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showRuleDialog(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add recurring'),
      ),
      body: rules.isEmpty
          ? const EmptyState(
              icon: Icons.event_repeat_rounded,
              title: 'Nothing recurring yet',
              message:
                  'Automate salary, regular expenses, or savings transfers.',
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 100),
              itemCount: rules.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, index) {
                final rule = rules[index];
                return Card(
                  child: ListTile(
                    onTap: () => _showRuleDialog(context, rule),
                    leading: CircleAvatar(
                      child: Icon(
                        rule.isTransfer
                            ? Icons.sync_alt_rounded
                            : rule.type == 'income'
                            ? Icons.arrow_downward_rounded
                            : Icons.arrow_upward_rounded,
                      ),
                    ),
                    title: Text(
                      rule.name,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    subtitle: Text(
                      '${rule.frequency == 'weekly' ? 'Weekly' : 'Monthly'} · Next ${shortDate(rule.nextRun)}',
                    ),
                    trailing: Text(
                      money(rule.amount),
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                );
              },
            ),
    );
  }

  Future<void> _showRuleDialog(
    BuildContext context, [
    RecurringRule? existing,
  ]) async {
    final app = context.read<AppProvider>();
    if (app.wallets.isEmpty) return;
    final name = TextEditingController(text: existing?.name ?? '');
    final amount = TextEditingController(
      text: existing == null ? '' : existing.amount.toStringAsFixed(2),
    );
    final note = TextEditingController(text: existing?.note ?? '');
    var type = existing?.type ?? 'expense';
    var category = existing?.category ?? 'Others';
    var frequency = existing?.frequency ?? 'monthly';
    var nextRun = existing?.nextRun ?? DateTime.now();
    WalletModel? wallet = app.wallets
        .where((item) => item.id == existing?.walletId)
        .firstOrNull;
    wallet ??= app.wallets.first;
    WalletModel? destination = app.wallets
        .where((item) => item.id == existing?.destinationWalletId)
        .firstOrNull;
    destination ??= app.wallets
        .where((item) => item.id != wallet?.id)
        .firstOrNull;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Add recurring' : 'Edit recurring'),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: name,
                    decoration: const InputDecoration(labelText: 'Name'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: amount,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Amount',
                      prefixText: 'PHP ',
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: type,
                    decoration: const InputDecoration(labelText: 'Type'),
                    items: const [
                      DropdownMenuItem(value: 'income', child: Text('Income')),
                      DropdownMenuItem(
                        value: 'expense',
                        child: Text('Expense'),
                      ),
                      DropdownMenuItem(
                        value: 'transfer',
                        child: Text('Savings transfer'),
                      ),
                    ],
                    onChanged: (value) => setDialogState(() => type = value!),
                  ),
                  if (type != 'transfer') ...[
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: category,
                      decoration: const InputDecoration(labelText: 'Category'),
                      items: categories
                          .map(
                            (item) => DropdownMenuItem(
                              value: item,
                              child: Text(item),
                            ),
                          )
                          .toList(),
                      onChanged: (value) =>
                          setDialogState(() => category = value!),
                    ),
                  ],
                  const SizedBox(height: 10),
                  DropdownButtonFormField<WalletModel>(
                    initialValue: wallet,
                    decoration: const InputDecoration(labelText: 'Wallet'),
                    items: app.wallets
                        .map(
                          (item) => DropdownMenuItem(
                            value: item,
                            child: Text(item.name),
                          ),
                        )
                        .toList(),
                    onChanged: (value) => setDialogState(() {
                      wallet = value;
                      if (destination?.id == wallet?.id) {
                        destination = app.wallets
                            .where((item) => item.id != wallet?.id)
                            .firstOrNull;
                      }
                    }),
                  ),
                  if (type == 'transfer') ...[
                    const SizedBox(height: 10),
                    DropdownButtonFormField<WalletModel>(
                      initialValue: destination,
                      decoration: const InputDecoration(labelText: 'To wallet'),
                      items: app.wallets
                          .where((item) => item.id != wallet?.id)
                          .map(
                            (item) => DropdownMenuItem(
                              value: item,
                              child: Text(item.name),
                            ),
                          )
                          .toList(),
                      onChanged: (value) =>
                          setDialogState(() => destination = value),
                    ),
                  ],
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: frequency,
                    decoration: const InputDecoration(labelText: 'Repeat'),
                    items: const [
                      DropdownMenuItem(value: 'weekly', child: Text('Weekly')),
                      DropdownMenuItem(
                        value: 'monthly',
                        child: Text('Monthly'),
                      ),
                    ],
                    onChanged: (value) =>
                        setDialogState(() => frequency = value!),
                  ),
                  const SizedBox(height: 10),
                  ListTile(
                    title: Text('Next date: ${shortDate(nextRun)}'),
                    trailing: const Icon(Icons.calendar_month_rounded),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2100),
                        initialDate: nextRun,
                      );
                      if (picked != null) {
                        setDialogState(() => nextRun = picked);
                      }
                    },
                  ),
                  TextField(
                    controller: note,
                    decoration: const InputDecoration(
                      labelText: 'Note (optional)',
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            if (existing?.id != null)
              TextButton(
                onPressed: () async {
                  await app.deleteRecurringRule(existing!.id!);
                  if (dialogContext.mounted) Navigator.pop(dialogContext);
                },
                child: const Text('Delete'),
              ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final parsed = double.tryParse(amount.text);
                if (name.text.trim().isEmpty ||
                    parsed == null ||
                    parsed <= 0 ||
                    wallet == null ||
                    (type == 'transfer' && destination == null)) {
                  return;
                }
                await app.saveRecurringRule(
                  RecurringRule(
                    id: existing?.id,
                    name: name.text.trim(),
                    amount: parsed,
                    type: type,
                    category: type == 'transfer' ? 'Savings' : category,
                    walletId: wallet!.id!,
                    walletName: wallet!.name,
                    destinationWalletId: type == 'transfer'
                        ? destination!.id
                        : null,
                    destinationWalletName: type == 'transfer'
                        ? destination!.name
                        : null,
                    note: note.text.trim(),
                    frequency: frequency,
                    nextRun: DateTime(
                      nextRun.year,
                      nextRun.month,
                      nextRun.day,
                      9,
                    ),
                  ),
                );
                if (dialogContext.mounted) Navigator.pop(dialogContext);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    name.dispose();
    amount.dispose();
    note.dispose();
  }
}
