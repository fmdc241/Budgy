import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/transaction_model.dart';
import '../providers/app_provider.dart';
import '../utils/constants.dart';
import '../utils/currency_formatter.dart';
import '../widgets/empty_state.dart';
import '../widgets/transaction_tile.dart';
import 'add_transaction_screen.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  String query = '';
  String type = 'all';
  String? category;
  int? walletId;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    var items = app.transactions.where((tx) {
      final matchesText = query.isEmpty || tx.note.toLowerCase().contains(query.toLowerCase()) || tx.category.toLowerCase().contains(query.toLowerCase());
      return matchesText &&
          (type == 'all' || tx.type == type) &&
          (category == null || tx.category == category) &&
          (walletId == null || tx.walletId == walletId);
    }).toList();
    final income = items.where((tx) => tx.isIncome).fold(0.0, (sum, tx) => sum + tx.amount);
    final expenses = items.where((tx) => !tx.isIncome).fold(0.0, (sum, tx) => sum + tx.amount);
    return Scaffold(
      appBar: AppBar(title: const Text('Transactions')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddTransactionScreen())),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          TextField(
            decoration: const InputDecoration(prefixIcon: Icon(Icons.search_rounded), hintText: 'Search transactions'),
            onChanged: (value) => setState(() => query = value),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              DropdownButton<String>(
                value: type,
                items: const [
                  DropdownMenuItem(value: 'all', child: Text('All')),
                  DropdownMenuItem(value: 'income', child: Text('Income')),
                  DropdownMenuItem(value: 'expense', child: Text('Expense')),
                ],
                onChanged: (value) => setState(() => type = value!),
              ),
              DropdownButton<String?>(
                value: category,
                hint: const Text('Category'),
                items: [const DropdownMenuItem<String?>(value: null, child: Text('All categories')), ...categories.map((c) => DropdownMenuItem(value: c, child: Text(c)))],
                onChanged: (value) => setState(() => category = value),
              ),
              DropdownButton<int?>(
                value: walletId,
                hint: const Text('Wallet'),
                items: [const DropdownMenuItem<int?>(value: null, child: Text('All wallets')), ...app.wallets.map((w) => DropdownMenuItem(value: w.id, child: Text(w.name)))],
                onChanged: (value) => setState(() => walletId = value),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(child: Text('Income\n${money(income)}', style: const TextStyle(fontWeight: FontWeight.w800))),
                  Expanded(child: Text('Expenses\n${money(expenses)}', style: const TextStyle(fontWeight: FontWeight.w800))),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (items.isEmpty)
            const EmptyState(icon: Icons.receipt_long_rounded, title: 'No transactions yet', message: 'Add your first income or expense.')
          else
            ...items.map((tx) => Padding(padding: const EdgeInsets.only(bottom: 10), child: TransactionTile(transaction: tx, onTap: () => _details(context, tx)))),
        ],
      ),
    );
  }

  void _details(BuildContext context, TransactionModel tx) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (_) => Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(tx.note.isEmpty ? tx.category : tx.note, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
            const SizedBox(height: 8),
            Text('${tx.walletName} · ${tx.category} · ${tx.type}'),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => AddTransactionScreen(transaction: tx)));
              },
              icon: const Icon(Icons.edit_rounded),
              label: const Text('Edit transaction'),
            ),
            TextButton.icon(
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: const Text('Delete transaction?'),
                    content: const Text('This cannot be undone.'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                      FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
                    ],
                  ),
                );
                if (ok == true && context.mounted) {
                  await context.read<AppProvider>().deleteTransaction(tx.id!);
                  if (context.mounted) Navigator.pop(context);
                }
              },
              icon: const Icon(Icons.delete_rounded),
              label: const Text('Delete'),
            ),
          ],
        ),
      ),
    );
  }
}
