import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/wallet_model.dart';
import '../providers/app_provider.dart';
import '../utils/currency_formatter.dart';
import '../widgets/wallet_card.dart';
import 'transfer_screen.dart';

class WalletsScreen extends StatelessWidget {
  const WalletsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Wallets'),
        actions: [
          IconButton(
            tooltip: 'Transfer money',
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const TransferScreen())),
            icon: const Icon(Icons.sync_alt_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _walletDialog(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add wallet'),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(18),
        itemCount: app.wallets.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, index) {
          final wallet = app.wallets[index];
          final txs = app.transactions.where(
            (tx) =>
                tx.walletId == wallet.id || tx.destinationWalletId == wallet.id,
          );
          final income = txs
              .where((tx) => tx.isIncome)
              .fold(0.0, (sum, tx) => sum + tx.amount);
          final expenses = txs
              .where((tx) => tx.isExpense)
              .fold(0.0, (sum, tx) => sum + tx.amount);
          return WalletCard(
            wallet: wallet,
            availableBalance: app.availableBalanceForWallet(wallet.id!),
            reservedBills:
                app.reservedBillsForWallet(wallet.id!) +
                app.reservedPayLaterForWallet(wallet.id!),
            income: income,
            expenses: expenses,
            onTap: () => _walletDialog(context, wallet),
          );
        },
      ),
    );
  }

  void _walletDialog(BuildContext context, [WalletModel? wallet]) {
    final app = context.read<AppProvider>();
    final reserved = wallet == null
        ? 0.0
        : app.reservedBillsForWallet(wallet.id!) +
              app.reservedPayLaterForWallet(wallet.id!);
    final name = TextEditingController(text: wallet?.name ?? '');
    final balance = TextEditingController(
      text: wallet == null
          ? '0'
          : app.availableBalanceForWallet(wallet.id!).toStringAsFixed(2),
    );
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(wallet == null ? 'Add wallet' : 'Edit wallet'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              decoration: const InputDecoration(labelText: 'Wallet name'),
            ),
            const SizedBox(height: 12),
            if (wallet == null)
              TextField(
                controller: balance,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Starting balance',
                  prefixText: 'PHP ',
                ),
              )
            else ...[
              const SizedBox(height: 8),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.account_balance_wallet_rounded),
                title: Text('Available: ${money(wallet.balance - reserved)}'),
                subtitle: reserved > 0
                    ? Text('${money(reserved)} reserved for payments')
                    : const Text('Based on recorded transactions'),
              ),
            ],
          ],
        ),
        actions: [
          if (wallet != null)
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _reconcileDialog(context, wallet);
              },
              child: const Text('Reconcile'),
            ),
          if (wallet != null)
            TextButton(
              onPressed: () async {
                await context.read<AppProvider>().deleteWallet(wallet.id!);
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Delete'),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final text = name.text.trim();
              final parsedBalance = double.tryParse(balance.text);
              if (text.isEmpty || parsedBalance == null) return;
              final model = WalletModel(
                id: wallet?.id,
                name: text,
                baseBalance: wallet?.baseBalance ?? 0,
                balance: wallet?.balance ?? parsedBalance,
                createdAt: wallet?.createdAt ?? DateTime.now(),
              );
              if (wallet == null) {
                await context.read<AppProvider>().saveWalletWithBalance(
                  model,
                  parsedBalance,
                );
              } else {
                await context.read<AppProvider>().saveWallet(model);
              }
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _reconcileDialog(BuildContext context, WalletModel wallet) {
    final app = context.read<AppProvider>();
    final current = wallet.balance;
    final controller = TextEditingController(text: current.toStringAsFixed(2));
    showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          final actual = double.tryParse(controller.text);
          final difference = actual == null ? null : actual - current;
          return AlertDialog(
            title: Text('Reconcile ${wallet.name}'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Current wallet balance: ${money(current)}'),
                  const SizedBox(height: 8),
                  const Text(
                    'Enter the full balance in your bank, e-wallet, or cash wallet, including money set aside for unpaid payments.',
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: controller,
                    autofocus: true,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Real wallet balance',
                      prefixText: 'PHP ',
                    ),
                    onChanged: (_) => setDialogState(() {}),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    difference == null
                        ? 'Enter your real balance.'
                        : difference.abs() < .005
                        ? 'Balances already match.'
                        : '${difference < 0 ? 'Decrease' : 'Increase'} wallet balance by ${money(difference.abs())}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'The adjustment appears in transaction and activity history but does not count as income, expenses, or budget spending.',
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: actual == null || difference!.abs() < .005
                    ? null
                    : () async {
                        await app.reconcileWallet(wallet, actual);
                        if (dialogContext.mounted) Navigator.pop(dialogContext);
                      },
                child: const Text('Record adjustment'),
              ),
            ],
          );
        },
      ),
    );
  }
}
