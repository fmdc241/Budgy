import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_provider.dart';
import '../utils/currency_formatter.dart';
import '../widgets/empty_state.dart';
import '../widgets/section_header.dart';
import '../widgets/summary_card.dart';
import '../widgets/transaction_tile.dart';
import 'add_transaction_screen.dart';
import 'transfer_screen.dart';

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
                    'Current balance',
                    style: TextStyle(
                      color: Theme.of(
                        context,
                      ).colorScheme.onPrimary.withValues(alpha: .78),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Savings excluded',
                    style: TextStyle(
                      color: Theme.of(
                        context,
                      ).colorScheme.onPrimary.withValues(alpha: .62),
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 8),
                  FittedBox(
                    child: Text(
                      money(app.spendableBalanceBeforeBills),
                      style: Theme.of(context).textTheme.headlineLarge
                          ?.copyWith(
                            color: Theme.of(context).colorScheme.onPrimary,
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Divider(
                    color: Theme.of(
                      context,
                    ).colorScheme.onPrimary.withValues(alpha: .24),
                    height: 1,
                  ),
                  const SizedBox(height: 10),
                  Text.rich(
                    TextSpan(
                      text: 'After unpaid payments  ',
                      children: [
                        TextSpan(
                          text: money(app.totalBalance),
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                    style: TextStyle(
                      color: Theme.of(
                        context,
                      ).colorScheme.onPrimary.withValues(alpha: .82),
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 4),
                  TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: Theme.of(context).colorScheme.onPrimary,
                      padding: EdgeInsets.zero,
                      alignment: Alignment.centerLeft,
                    ),
                    onPressed: () => _showBalanceBreakdown(context, app),
                    child: const Text('View breakdown'),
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

              if (app.hasActiveBudget('weekly') ||
                  app.hasActiveBudget('monthly'))
                _BudgetSummaryPager(app: app),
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
                'Save money',
                Icons.savings_rounded,
                () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const TransferScreen()),
                ),
              ),
              _Action(
                'Budget',
                Icons.pie_chart_rounded,
                () => onNavigate?.call(2),
              ),
              _Action(
                'Payments',
                Icons.receipt_long_rounded,
                () => onNavigate?.call(3),
              ),
            ],
          ),
          SectionHeader(
            title: 'Recent transactions',
            action: TextButton(
              onPressed: () => onNavigate?.call(1),
              child: const Text('See all'),
            ),
          ),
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

  void _showBalanceBreakdown(BuildContext context, AppProvider app) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Balance breakdown',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Current balance'),
              trailing: Text(money(app.spendableBalanceBeforeBills)),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Unpaid bills this month'),
              trailing: Text('-${money(app.totalReservedBills)}'),
            ),
            if (app.totalReservedPayLater > 0)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Unpaid PayLater this month'),
                trailing: Text('-${money(app.totalReservedPayLater)}'),
              ),
            const Divider(),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('After unpaid payments'),
              trailing: Text(
                money(app.totalBalance),
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Unpaid payments are set aside for planning. Bill payments become expenses when you mark them as paid. Savings are shown separately.',
            ),
          ],
        ),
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

class _BudgetSummaryPager extends StatefulWidget {
  const _BudgetSummaryPager({required this.app});

  final AppProvider app;

  @override
  State<_BudgetSummaryPager> createState() => _BudgetSummaryPagerState();
}

class _BudgetSummaryPagerState extends State<_BudgetSummaryPager> {
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final pages = <_BudgetPage>[
      if (widget.app.hasActiveBudget('weekly'))
        _BudgetPage(
          title: 'Current budget period',
          value: money(widget.app.remainingWeeklyBudget),
          icon: Icons.view_week_rounded,
        ),
      if (widget.app.hasActiveBudget(
        'weekly',
        DateTime.now().add(const Duration(days: 7)),
      ))
        _BudgetPage(
          title: 'Next budget period',
          value: money(
            widget.app.remainingBudget(
              'weekly',
              DateTime.now().add(const Duration(days: 7)),
            ),
          ),
          icon: Icons.upcoming_rounded,
        ),
      if (widget.app.hasActiveBudget('monthly'))
        _BudgetPage(
          title: 'Monthly budget left',
          value: money(widget.app.remainingMonthlyBudget),
          icon: Icons.calendar_month_rounded,
        ),
    ];

    if (pages.length == 1) {
      return _BudgetPageCard(page: pages.first);
    }
    if (_page >= pages.length) _page = 0;

    return Stack(
      children: [
        PageView.builder(
          key: ValueKey(pages.map((page) => page.title).join()),
          itemCount: pages.length,
          onPageChanged: (value) => setState(() => _page = value),
          itemBuilder: (_, index) => _BudgetPageCard(page: pages[index]),
        ),
        Positioned(
          top: 18,
          right: 18,
          child: Row(
            children: List.generate(
              pages.length,
              (index) => AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: index == _page ? 14 : 6,
                height: 6,
                margin: const EdgeInsets.only(left: 4),
                decoration: BoxDecoration(
                  color: index == _page
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context).colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _BudgetPageCard extends StatelessWidget {
  const _BudgetPageCard({required this.page});

  final _BudgetPage page;

  @override
  Widget build(BuildContext context) => SummaryCard(
    title: page.title,
    value: page.value,
    icon: page.icon,
    color: Colors.orange,
  );
}

class _BudgetPage {
  const _BudgetPage({
    required this.title,
    required this.value,
    required this.icon,
  });

  final String title;
  final String value;
  final IconData icon;
}
