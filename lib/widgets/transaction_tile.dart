import 'package:flutter/material.dart';

import '../models/transaction_model.dart';
import '../utils/constants.dart';
import '../utils/currency_formatter.dart';
import '../utils/date_formatter.dart';

class TransactionTile extends StatelessWidget {
  const TransactionTile({super.key, required this.transaction, this.onTap});

  final TransactionModel transaction;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = transaction.isAdjustment
        ? Colors.orange
        : transaction.isTransfer
        ? Colors.blue
        : transaction.isIncome
        ? Colors.green
        : Colors.red;
    return Card(
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: .12),
          foregroundColor: color,
          child: Icon(
            transaction.isAdjustment
                ? Icons.balance_rounded
                : transaction.isTransfer
                ? Icons.sync_alt_rounded
                : categoryIcon(transaction.category),
          ),
        ),
        title: Text(
          transaction.note.isEmpty ? transaction.category : transaction.note,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          '${transaction.isTransfer ? '${transaction.walletName} → ${transaction.destinationWalletName ?? 'Wallet'}' : transaction.walletName} - ${shortDate(transaction.date)}'
          '${transaction.excludeFromBudget ? ' - Excluded from budget' : ''}'
          '${transaction.isBudgetSpread ? ' - ${transaction.budgetInstallments} ${transaction.budgetSpreadType} budget installments' : ''}',
        ),
        trailing: Text(
          '${transaction.isTransfer ? '' : (transaction.type == 'adjustment_in' || transaction.isIncome ? '+' : '-')}${money(transaction.amount)}',
          style: TextStyle(color: color, fontWeight: FontWeight.w800),
        ),
      ),
    );
  }
}
