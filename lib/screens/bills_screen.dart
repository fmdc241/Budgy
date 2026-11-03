import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/bill_model.dart';
import '../models/wallet_model.dart';
import '../providers/app_provider.dart';
import '../utils/constants.dart';
import '../utils/currency_formatter.dart';
import '../utils/date_formatter.dart';
import '../widgets/empty_state.dart';
import 'pay_later_screen.dart';

class BillsScreen extends StatefulWidget {
  const BillsScreen({super.key});

  @override
  State<BillsScreen> createState() => _BillsScreenState();
}

class _BillsScreenState extends State<BillsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Payments'),
        bottom: TabBar(
          controller: _tabs,
          tabs: const [
            Tab(text: 'Bills'),
            Tab(text: 'PayLater'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _tabs.index == 0
            ? _billDialog(context)
            : showPayLaterDialog(context),
        icon: const Icon(Icons.add_rounded),
        label: AnimatedBuilder(
          animation: _tabs,
          builder: (_, __) =>
              Text(_tabs.index == 0 ? 'Add bill' : 'Add PayLater'),
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          app.bills.isEmpty
              ? const EmptyState(
                  icon: Icons.receipt_long_rounded,
                  title: 'No monthly bills',
                  message:
                      'Set bills like electricity, internet, rent, or subscriptions.',
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(18),
                  itemCount: app.bills.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, index) {
                    final bill = app.bills[index];
                    final paid = bill.lastPaidMonth == monthKey(DateTime.now());
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          child: Icon(categoryIcon(bill.category)),
                        ),
                        title: Text(
                          '${bill.name} (${paid
                              ? 'Paid this month'
                              : bill.isActive
                              ? 'Unpaid'
                              : 'Inactive'})',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        subtitle: Text(
                          'Due every ${_dayLabel(bill.dueDay)} · ${bill.category}${bill.walletName == null ? '' : ' · ${bill.walletName}'}',
                        ),
                        trailing: Text(
                          money(bill.amount),
                          style: const TextStyle(fontWeight: FontWeight.w900),
                        ),
                        onTap: () => _details(context, bill),
                      ),
                    );
                  },
                ),
          const PayLaterScreen(),
        ],
      ),
    );
  }

  void _details(BuildContext context, BillModel bill) {
    final app = context.read<AppProvider>();
    final paid = bill.lastPaidMonth == monthKey(DateTime.now());
    var saving = false;
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                bill.name,
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 6),
              Text('${money(bill.amount)} due every ${_dayLabel(bill.dueDay)}'),
              const SizedBox(height: 16),
              Card(
                child: ListTile(
                  leading: Icon(
                    paid ? Icons.check_circle_rounded : Icons.schedule_rounded,
                  ),
                  title: Text(
                    paid ? 'Paid this month' : 'Waiting for your payment',
                  ),
                  subtitle: const Text(
                    'Tap Mark as paid after paying. The payment is recorded as an expense on that date. Unpaid bills stay set aside in your available balance.',
                  ),
                ),
              ),
              if (!paid && bill.isActive && bill.walletId != null)
                StatefulBuilder(
                  builder: (sheetContext, setState) => FilledButton.icon(
                    onPressed: saving
                        ? null
                        : () async {
                            setState(() => saving = true);
                            try {
                              final recorded = await app.payBill(bill.id!);
                              if (!context.mounted || !sheetContext.mounted) {
                                return;
                              }
                              Navigator.pop(sheetContext);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    recorded
                                        ? 'Payment recorded for ${bill.name}'
                                        : 'This bill is already paid or unavailable.',
                                  ),
                                ),
                              );
                            } catch (_) {
                              if (!sheetContext.mounted) return;
                              setState(() => saving = false);
                              ScaffoldMessenger.of(sheetContext).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Could not record payment. Please try again.',
                                  ),
                                ),
                              );
                            }
                          },
                    icon: const Icon(Icons.check_rounded),
                    label: Text(saving ? 'Recording…' : 'Mark as paid'),
                  ),
                ),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  _billDialog(context, bill);
                },
                icon: const Icon(Icons.edit_rounded),
                label: const Text('Edit bill'),
              ),
              TextButton.icon(
                onPressed: () async {
                  await context.read<AppProvider>().deleteBill(bill.id!);
                  if (context.mounted) Navigator.pop(context);
                },
                icon: const Icon(Icons.delete_rounded),
                label: const Text('Delete'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _billDialog(BuildContext context, [BillModel? bill]) {
    final app = context.read<AppProvider>();
    final name = TextEditingController(text: bill?.name ?? '');
    final amount = TextEditingController(
      text: bill == null ? '' : bill.amount.toStringAsFixed(2),
    );
    int dueDay = bill?.dueDay ?? DateTime.now().day.clamp(1, 28);
    String category = bill?.category ?? 'Bills';
    WalletModel? wallet = bill?.walletId == null
        ? (app.wallets.isEmpty ? null : app.wallets.first)
        : app.wallets.where((w) => w.id == bill!.walletId).firstOrNull;

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(bill == null ? 'Add monthly bill' : 'Edit monthly bill'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: name,
                  decoration: const InputDecoration(labelText: 'Bill name'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amount,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Monthly amount',
                    prefixText: 'PHP ',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  value: dueDay,
                  items: List.generate(28, (index) => index + 1)
                      .map(
                        (day) => DropdownMenuItem(
                          value: day,
                          child: Text('Day $day'),
                        ),
                      )
                      .toList(),
                  decoration: const InputDecoration(labelText: 'Due day'),
                  onChanged: (value) {
                    if (value != null) setState(() => dueDay = value);
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: category,
                  items: categories
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  decoration: const InputDecoration(labelText: 'Category'),
                  onChanged: (value) {
                    if (value != null) setState(() => category = value);
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<WalletModel>(
                  value: wallet,
                  items: app.wallets
                      .map(
                        (wallet) => DropdownMenuItem<WalletModel>(
                          value: wallet,
                          child: Text(wallet.name),
                        ),
                      )
                      .toList(),
                  decoration: const InputDecoration(
                    labelText: 'Wallet to deduct from',
                    helperText:
                        'Set aside until you tap Mark as paid. No automatic payment.',
                  ),
                  onChanged: (value) => setState(() => wallet = value),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final parsed = double.tryParse(amount.text);
                final trimmedName = name.text.trim();
                if (trimmedName.isEmpty ||
                    parsed == null ||
                    parsed <= 0 ||
                    wallet == null) {
                  return;
                }
                await context.read<AppProvider>().saveBill(
                  BillModel(
                    id: bill?.id,
                    name: trimmedName,
                    amount: parsed,
                    dueDay: dueDay,
                    category: category,
                    walletId: wallet?.id,
                    walletName: wallet?.name,
                    lastPaidMonth: bill?.lastPaidMonth,
                    isActive: bill?.isActive ?? true,
                    createdAt: bill?.createdAt ?? DateTime.now(),
                  ),
                );
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  String _dayLabel(int day) {
    if (day == 1 || day == 21) return '${day}st';
    if (day == 2 || day == 22) return '${day}nd';
    if (day == 3 || day == 23) return '${day}rd';
    return '${day}th';
  }
}
