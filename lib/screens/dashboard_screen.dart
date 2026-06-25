import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_provider.dart';
import '../utils/currency_formatter.dart';
import '../widgets/empty_state.dart';
import '../widgets/section_header.dart';
import '../widgets/summary_card.dart';
import '../widgets/transaction_tile.dart';
import 'add_transaction_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, this.onNavigate});

  final ValueChanged<int>? onNavigate;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final recent = app.transactions.take(5).toList();
    return Scaffold(
      appBar: AppBar(title: const _BudgyHeader()),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Card(
            color: Theme.of(context).colorScheme.primary,
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Total balance',
                    style: TextStyle(
                      color: Theme.of(
                        context,
                      ).colorScheme.onPrimary.withValues(alpha: .78),
                    ),
                  ),
                  const SizedBox(height: 8),
                  FittedBox(
                    child: Text(
                      money(app.totalBalance),
                      style: Theme.of(context).textTheme.headlineLarge
                          ?.copyWith(
                            color: Theme.of(context).colorScheme.onPrimary,
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          GridView(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: MediaQuery.sizeOf(context).width > 420 ? 3 : 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              mainAxisExtent: 152,
            ),
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              SummaryCard(
                title: 'Income this month',
                value: money(app.incomeThisMonth()),
                icon: Icons.arrow_downward_rounded,
                color: Colors.green,
              ),
              SummaryCard(
                title: 'Expenses this month',
                value: money(app.expensesThisMonth()),
                icon: Icons.arrow_upward_rounded,
                color: Colors.red,
              ),
              SummaryCard(
                title: 'Total savings',
                value: money(app.totalSavings),
                icon: Icons.savings_rounded,
                color: Colors.teal,
              ),
              SummaryCard(
                title: 'Monthly budget left',
                value: money(app.remainingMonthlyBudget),
                icon: Icons.pie_chart_rounded,
                color: Colors.orange,
              ),
            ],
          ),
          const SectionHeader(title: 'Quick actions'),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _Action(
                'Add income',
                Icons.add_rounded,
                () => _openTx(context, 'income'),
              ),
              _Action(
                'Add expense',
                Icons.remove_rounded,
                () => _openTx(context, 'expense'),
              ),
              _Action(
                'Budget',
                Icons.pie_chart_rounded,
                () => onNavigate?.call(3),
              ),
              _Action('Goals', Icons.flag_rounded, () => onNavigate?.call(4)),
              _Action(
                'Reports',
                Icons.bar_chart_rounded,
                () => onNavigate?.call(5),
              ),
              _Action(
                'Can I afford this?',
                Icons.help_rounded,
                () => onNavigate?.call(6),
              ),
            ],
          ),
          const SectionHeader(title: 'Recent transactions'),
          if (recent.isEmpty)
            const EmptyState(
              icon: Icons.receipt_long_rounded,
              title: 'No transactions yet',
              message: 'Start by adding your first income or expense.',
            )
          else
            ...recent.map(
              (tx) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: TransactionTile(transaction: tx),
              ),
            ),
        ],
      ),
    );
  }

  void _openTx(BuildContext context, String type) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AddTransactionScreen(initialType: type),
      ),
    );
  }
}

class _BudgyHeader extends StatelessWidget {
  const _BudgyHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.asset(
            'assets/images/budgy_logo.png',
            width: 40,
            height: 40,
            fit: BoxFit.cover,
          ),
        ),
        const SizedBox(width: 10),
        Text(
          'Budgy',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ],
    );
  }
}

class _Action extends StatelessWidget {
  const _Action(this.label, this.icon, this.onTap);
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => ActionChip(
    avatar: Icon(icon, size: 18),
    label: Text(label),
    onPressed: onTap,
  );
}
