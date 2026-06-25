import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/wallet_model.dart';
import '../providers/app_provider.dart';
import '../widgets/wallet_card.dart';

class WalletsScreen extends StatelessWidget {
  const WalletsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Wallets')),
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
          final txs = app.transactions.where((tx) => tx.walletId == wallet.id);
          final income = txs.where((tx) => tx.isIncome).fold(0.0, (sum, tx) => sum + tx.amount);
          final expenses = txs.where((tx) => !tx.isIncome).fold(0.0, (sum, tx) => sum + tx.amount);
          return WalletCard(wallet: wallet, income: income, expenses: expenses, onTap: () => _walletDialog(context, wallet));
        },
      ),
    );
  }

  void _walletDialog(BuildContext context, [WalletModel? wallet]) {
    final name = TextEditingController(text: wallet?.name ?? '');
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(wallet == null ? 'Add wallet' : 'Edit wallet'),
        content: TextField(controller: name, decoration: const InputDecoration(labelText: 'Wallet name')),
        actions: [
          if (wallet != null)
            TextButton(
              onPressed: () async {
                await context.read<AppProvider>().deleteWallet(wallet.id!);
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Delete'),
            ),
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              final text = name.text.trim();
              if (text.isEmpty) return;
              await context.read<AppProvider>().saveWallet(WalletModel(id: wallet?.id, name: text, balance: wallet?.balance ?? 0, createdAt: wallet?.createdAt ?? DateTime.now()));
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
