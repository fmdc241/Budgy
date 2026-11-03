import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/transaction_model.dart';
import '../models/wallet_model.dart';
import '../providers/app_provider.dart';
import '../utils/constants.dart';
import '../utils/currency_formatter.dart';

class AffordScreen extends StatefulWidget {
  const AffordScreen({super.key});

  @override
  State<AffordScreen> createState() => _AffordScreenState();
}

class _AffordScreenState extends State<AffordScreen> {
  final item = TextEditingController();
  final price = TextEditingController();
  String? category;
  WalletModel? wallet;
  _Result? result;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    wallet ??= app.wallets.isEmpty ? null : app.wallets.first;
    category ??= categories.first;
    return Scaffold(
      appBar: AppBar(title: const Text('Can I afford this?')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          TextField(
            controller: item,
            decoration: const InputDecoration(labelText: 'Item name'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: price,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Item price',
              prefixText: '₱ ',
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: category,
            items: categories
                .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                .toList(),
            decoration: const InputDecoration(labelText: 'Category'),
            onChanged: (value) => setState(() => category = value),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<WalletModel>(
            value: wallet,
            items: app.wallets
                .map((w) => DropdownMenuItem(value: w, child: Text(w.name)))
                .toList(),
            decoration: const InputDecoration(labelText: 'Wallet to use'),
            onChanged: (value) => setState(() => wallet = value),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: () => _analyze(app),
            icon: const Icon(Icons.auto_graph_rounded),
            label: const Text('Check'),
          ),
          if (result != null) ...[
            const SizedBox(height: 18),
            Card(
              color: result!.color.withValues(alpha: .12),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(result!.icon, color: result!.color, size: 34),
                    const SizedBox(height: 12),
                    Text(
                      result!.title,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(
                            fontWeight: FontWeight.w900,
                            color: result!.color,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(result!.message),
                    const SizedBox(height: 14),
                    Text(
                      result!.detail,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (result!.canSave)
                      FilledButton(
                        onPressed: () async {
                          await app.saveTransaction(
                            TransactionModel(
                              amount: double.parse(price.text),
                              type: 'expense',
                              category: category!,
                              walletId: wallet!.id!,
                              walletName: wallet!.name,
                              note: item.text.trim().isEmpty
                                  ? category!
                                  : item.text.trim(),
                              date: DateTime.now(),
                            ),
                          );
                          setState(() => result = null);
                        },
                        child: const Text('Save as expense'),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _analyze(AppProvider app) {
    final amount = double.tryParse(price.text);
    if (amount == null || amount <= 0 || wallet == null || category == null) {
      return;
    }
    final budget = app.budgetFor(category!);
    final remainingCategory = budget == null
        ? null
        : app.remainingForBudget(budget);
    final leftInWallet = wallet!.balance - amount;
    if (wallet!.balance < amount) {
      result = _Result(
        'Not recommended',
        'Your selected wallet does not have enough balance.',
        'This would leave ${money(leftInWallet)} in ${wallet!.name}.',
        Colors.red,
        Icons.block_rounded,
        false,
      );
    } else if (remainingCategory == null) {
      final cautious = amount > wallet!.balance * .4;
      result = cautious
          ? _Result(
              'Buy with caution',
              'You can buy this, but it will use a lot of this wallet.',
              'This will leave ${money(leftInWallet)} in ${wallet!.name}.',
              Colors.orange,
              Icons.warning_rounded,
              true,
            )
          : _Result(
              'Safe to buy',
              'You still have enough room in your wallet.',
              'This will leave ${money(leftInWallet)} in ${wallet!.name}.',
              Colors.green,
              Icons.check_circle_rounded,
              true,
            );
    } else if (amount < remainingCategory * .3) {
      result = _Result(
        'Safe to buy',
        'This purchase fits your current budget.',
        'This will leave ${money(leftInWallet)} in ${wallet!.name}.',
        Colors.green,
        Icons.check_circle_rounded,
        true,
      );
    } else if (amount <= remainingCategory * .7) {
      result = _Result(
        'Buy with caution',
        'You can buy this, but it will use most of your remaining budget.',
        'Category budget left after this: ${money(remainingCategory - amount)}.',
        Colors.orange,
        Icons.warning_rounded,
        true,
      );
    } else {
      result = _Result(
        'Not recommended',
        'Not a good idea right now. This may affect your savings goal.',
        'Category budget left after this: ${money(remainingCategory - amount)}.',
        Colors.red,
        Icons.block_rounded,
        false,
      );
    }
    setState(() {});
  }
}

class _Result {
  _Result(
    this.title,
    this.message,
    this.detail,
    this.color,
    this.icon,
    this.canSave,
  );
  final String title;
  final String message;
  final String detail;
  final Color color;
  final IconData icon;
  final bool canSave;
}
