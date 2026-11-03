import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/transaction_model.dart';
import '../models/wallet_model.dart';
import '../providers/app_provider.dart';
import '../utils/currency_formatter.dart';

class TransferScreen extends StatefulWidget {
  const TransferScreen({super.key, this.transfer});

  final TransactionModel? transfer;

  @override
  State<TransferScreen> createState() => _TransferScreenState();
}

class _TransferScreenState extends State<TransferScreen> {
  final formKey = GlobalKey<FormState>();
  final amount = TextEditingController();
  final note = TextEditingController();
  WalletModel? source;
  WalletModel? destination;
  DateTime date = DateTime.now();
  bool initializedWallets = false;

  @override
  void initState() {
    super.initState();
    final transfer = widget.transfer;
    amount.text = transfer == null ? '' : transfer.amount.toStringAsFixed(2);
    note.text = transfer?.note ?? '';
    date = transfer?.date ?? DateTime.now();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (initializedWallets) return;
    initializedWallets = true;
    final app = context.read<AppProvider>();
    if (app.wallets.length < 2) return;
    final transfer = widget.transfer;
    if (transfer != null) {
      source = app.wallets
          .where((wallet) => wallet.id == transfer.walletId)
          .firstOrNull;
      destination = app.wallets
          .where((wallet) => wallet.id == transfer.destinationWalletId)
          .firstOrNull;
      return;
    }
    destination = app.wallets
        .where((wallet) => wallet.name.toLowerCase().contains('saving'))
        .firstOrNull;
    source = app.wallets
        .where((wallet) => wallet.id != destination?.id)
        .firstOrNull;
    destination ??= app.wallets
        .where((wallet) => wallet.id != source?.id)
        .firstOrNull;
  }

  @override
  void dispose() {
    amount.dispose();
    note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    if (app.wallets.length < 2) {
      return Scaffold(
        appBar: AppBar(title: const Text('Transfer money')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.account_balance_wallet_rounded, size: 56),
                const SizedBox(height: 16),
                Text(
                  'Add another wallet first',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                const Text(
                  'A transfer needs a source wallet and a destination wallet.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      );
    }

    final available = source == null
        ? 0.0
        : app.availableBalanceForWallet(source!.id!) +
              (widget.transfer?.walletId == source!.id
                  ? widget.transfer!.amount
                  : 0);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.transfer == null ? 'Save money' : 'Edit transfer'),
      ),
      body: Form(
        key: formKey,
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Card(
              color: Theme.of(context).colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Icon(Icons.savings_rounded),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Transfers move your money without counting it as income, an expense, or budget spending.',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: amount,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Amount to save',
                prefixText: 'PHP ',
              ),
              validator: (value) {
                final parsed = double.tryParse(value ?? '');
                if (parsed == null || parsed <= 0) {
                  return 'Enter an amount greater than zero.';
                }
                if (parsed > available) {
                  return 'Only ${money(available)} is available.';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<WalletModel>(
              initialValue: source,
              decoration: const InputDecoration(labelText: 'From wallet'),
              items: app.wallets
                  .where((wallet) => wallet.id != destination?.id)
                  .map(
                    (wallet) => DropdownMenuItem(
                      value: wallet,
                      child: Text(wallet.name),
                    ),
                  )
                  .toList(),
              validator: (value) => value == null ? 'Choose a wallet.' : null,
              onChanged: (value) => setState(() => source = value),
            ),
            if (source != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
                child: Text(
                  'Available: ${money(available)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            const SizedBox(height: 12),
            DropdownButtonFormField<WalletModel>(
              initialValue: destination,
              decoration: const InputDecoration(labelText: 'To wallet'),
              items: app.wallets
                  .where((wallet) => wallet.id != source?.id)
                  .map(
                    (wallet) => DropdownMenuItem(
                      value: wallet,
                      child: Text(wallet.name),
                    ),
                  )
                  .toList(),
              validator: (value) => value == null ? 'Choose a wallet.' : null,
              onChanged: (value) => setState(() => destination = value),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: note,
              decoration: const InputDecoration(
                labelText: 'Note (optional)',
                hintText: 'Emergency fund, vacation, etc.',
              ),
            ),
            const SizedBox(height: 12),
            ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              tileColor: Theme.of(
                context,
              ).colorScheme.surfaceContainerHighest.withValues(alpha: .45),
              leading: const Icon(Icons.calendar_today_rounded),
              title: Text('${date.month}/${date.day}/${date.year}'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2100),
                  initialDate: date,
                );
                if (picked != null) setState(() => date = picked);
              },
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.savings_rounded),
              label: const Text('Transfer to savings'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!formKey.currentState!.validate() ||
        source == null ||
        destination == null ||
        source!.id == destination!.id) {
      return;
    }
    await context.read<AppProvider>().saveTransaction(
      TransactionModel(
        id: widget.transfer?.id,
        amount: double.parse(amount.text),
        type: 'transfer',
        category: 'Savings',
        walletId: source!.id!,
        walletName: source!.name,
        destinationWalletId: destination!.id!,
        destinationWalletName: destination!.name,
        note: note.text.trim(),
        date: date,
        excludeFromBudget: true,
      ),
    );
    if (mounted) Navigator.pop(context);
  }
}
