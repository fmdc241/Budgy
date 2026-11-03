import 'package:flutter/material.dart';

import '../models/wallet_model.dart';
import '../utils/currency_formatter.dart';

class WalletCard extends StatelessWidget {
  const WalletCard({
    super.key,
    required this.wallet,
    required this.availableBalance,
    required this.reservedBills,
    required this.income,
    required this.expenses,
    this.onTap,
  });

  final WalletModel wallet;
  final double availableBalance;
  final double reservedBills;
  final double income;
  final double expenses;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.all(16),
        leading: CircleAvatar(
          backgroundColor: Theme.of(
            context,
          ).colorScheme.primary.withValues(alpha: .12),
          foregroundColor: Theme.of(context).colorScheme.primary,
          child: const Icon(Icons.account_balance_wallet_rounded),
        ),
        title: Text(
          wallet.name,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        subtitle: Text('Income ${money(income)} · Expenses ${money(expenses)}'),
        trailing: Text(
          money(availableBalance),
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
    );
  }
}
