import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/budget_model.dart';
import '../providers/app_provider.dart';
import '../utils/constants.dart';
import '../utils/currency_formatter.dart';
import '../utils/date_formatter.dart';
import '../widgets/budget_progress_card.dart';
import '../widgets/empty_state.dart';

class BudgetScreen extends StatelessWidget {
  const BudgetScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final active = app.budgets.where(app.isBudgetActive).toList();
    final monthlyLinked = app.hasActiveBudget('weekly');

    return Scaffold(
      appBar: AppBar(title: const Text('Budget')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _budgetDialog(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add budget'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 96),
        children: [
          _BalanceBudgetPlanner(app: app),
          const SizedBox(height: 14),
          if (active.isEmpty)
            const EmptyState(
              icon: Icons.pie_chart_rounded,
              title: 'No budget set',
              message:
                  'Use Adjust to available balance above, or add a budget manually.',
            )
          else ...[
            if (app.hasActiveBudget('weekly')) ...[
              _WeeklyForecast(app: app),
              const SizedBox(height: 14),
            ],
            if (monthlyLinked) ...[
              Card(
                child: ListTile(
                  leading: const Icon(Icons.link_rounded),
                  title: const Text('Monthly budget linked to weekly'),
                  subtitle: Text(
                    app.futureRebalancedMonthlyLimit() > 0
                        ? '${money(app.futureRebalancedMonthlyLimit())} allocated across the future weekly periods this month. The current period is excluded.'
                        : 'The monthly summary combines each weekly period and prorates the final 2–3 days.',
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
            for (var index = 0; index < active.length; index++) ...[
              BudgetProgressCard(
                budget: active[index],
                spent: app.spentForBudget(active[index]),
                periodLimit: app.limitForBudgetPeriod(active[index]),
                rolloverOverage: app.rolloverOverageForBudget(active[index]),
                recoveryAllocation: app.recoveryForBudget(active[index]),
                onTap: () => _budgetDialog(context, active[index]),
              ),
              if (index != active.length - 1) const SizedBox(height: 10),
            ],
          ],
        ],
      ),
    );
  }

  void _budgetDialog(BuildContext context, [BudgetModel? budget]) {
    String category = budget?.category ?? 'All categories';
    String periodType = budget?.periodType ?? 'monthly';
    bool isRecurring = budget?.isRecurring ?? false;
    final limit = TextEditingController(
      text: budget == null ? '' : budget.limit.toStringAsFixed(2),
    );

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(budget == null ? 'Add budget' : 'Edit budget'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(
                      value: 'weekly',
                      label: Text('Weekly'),
                      icon: Icon(Icons.view_week_rounded),
                    ),
                    ButtonSegment(
                      value: 'monthly',
                      label: Text('Monthly'),
                      icon: Icon(Icons.calendar_month_rounded),
                    ),
                  ],
                  selected: {periodType},
                  onSelectionChanged: (value) =>
                      setState(() => periodType = value.first),
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Repeat automatically'),
                  subtitle: Text(
                    isRecurring
                        ? periodType == 'weekly'
                              ? 'Periods begin on days 1, 8, 15, 22, and 29'
                              : 'Reset on the 1st of every month'
                        : periodType == 'weekly'
                        ? 'Use for this budget period only'
                        : 'Use for this month only',
                  ),
                  value: isRecurring,
                  onChanged: (value) => setState(() => isRecurring = value),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: category,
                  items: ['All categories', ...categories]
                      .map(
                        (item) =>
                            DropdownMenuItem(value: item, child: Text(item)),
                      )
                      .toList(),
                  decoration: const InputDecoration(
                    labelText: 'Category (optional)',
                  ),
                  onChanged: (value) {
                    if (value != null) setState(() => category = value);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: limit,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: periodType == 'weekly'
                        ? 'Weekly limit'
                        : 'Monthly limit',
                    prefixText: 'PHP ',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            if (budget != null)
              TextButton(
                onPressed: () async {
                  await context.read<AppProvider>().deleteBudget(budget.id!);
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
                final parsed = double.tryParse(limit.text);
                if (parsed == null || parsed <= 0) return;

                await context.read<AppProvider>().saveBudget(
                  BudgetModel(
                    id: budget?.id,
                    category: category == 'All categories' ? null : category,
                    periodType: periodType,
                    periodKey: budgetPeriodKey(periodType, DateTime.now()),
                    isRecurring: isRecurring,
                    limit: parsed,
                    recoveryAmount: periodType == budget?.periodType
                        ? budget?.recoveryAmount ?? 0
                        : 0,
                    recoveryCoveredDeficit: periodType == budget?.periodType
                        ? budget?.recoveryCoveredDeficit ?? 0
                        : 0,
                    recoverySourceKey: periodType == budget?.periodType
                        ? budget?.recoverySourceKey
                        : null,
                    recoveryStartKey: periodType == budget?.periodType
                        ? budget?.recoveryStartKey
                        : null,
                    recoveryInstallments: periodType == budget?.periodType
                        ? budget?.recoveryInstallments ?? 0
                        : 0,
                    rebalanceStartKey: periodType == budget?.periodType
                        ? budget?.rebalanceStartKey
                        : null,
                    rebalanceEndMonth: periodType == budget?.periodType
                        ? budget?.rebalanceEndMonth
                        : null,
                    rebalanceDailyLimit: periodType == budget?.periodType
                        ? budget?.rebalanceDailyLimit ?? 0
                        : 0,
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
}

class _BalanceBudgetPlanner extends StatelessWidget {
  const _BalanceBudgetPlanner({required this.app});

  final AppProvider app;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: const CircleAvatar(child: Icon(Icons.auto_graph_rounded)),
      title: const Text(
        'Adjust to available balance',
        style: TextStyle(fontWeight: FontWeight.w800),
      ),
      subtitle: Text(
        '${money(app.totalBalance)} available after reserved payments · '
        '${app.futureBudgetDaysThisMonth()} days in future periods',
      ),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => _showPlanner(context),
    ),
  );

  Future<void> _showPlanner(BuildContext context) async {
    final weekly = app.overallWeeklyBudget();
    final futureDays = app.futureBudgetDaysThisMonth();
    final canApply = weekly != null && futureDays > 0;
    final buffer = TextEditingController(text: '0');
    var safetyBuffer = 0.0;
    final apply = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) {
          final recommended = app.affordableBudgetLimit(
            periodType: 'weekly',
            safetyBuffer: safetyBuffer,
          );
          return AlertDialog(
            title: const Text('Rebalance future periods'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    canApply
                        ? 'Starts ${weekRangeTitle(app.nextBudgetPeriod())}. The current period and its negative balance will not carry into the new allocation.'
                        : weekly == null
                        ? 'Add an overall weekly budget first. Budgy needs its normal weekly limit as the maximum.'
                        : 'There are no future budget periods left this month.',
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: buffer,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Safety buffer to keep untouched',
                      prefixText: 'PHP ',
                    ),
                    onChanged: (value) => setState(
                      () => safetyBuffer = (double.tryParse(value) ?? 0)
                          .clamp(0, double.infinity)
                          .toDouble(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _PlannerRow(
                    label: 'Available after payments',
                    value: money(app.totalBalance),
                  ),
                  _PlannerRow(
                    label: 'Safety buffer',
                    value: '-${money(safetyBuffer)}',
                  ),
                  const Divider(),
                  _PlannerRow(
                    label: 'Normal weekly limit',
                    value: weekly == null ? 'Not set' : money(weekly.limit),
                  ),
                  _PlannerRow(
                    label: 'Future full-week allocation',
                    value: money(recommended),
                    emphasized: true,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Budgy uses the lower of your normal weekly limit or what your available balance can support. The final short period is prorated.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Transactions, wallet balances, and the normal weekly limit will not change. Current overspending remains visible as history only.',
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: canApply
                    ? () => Navigator.pop(dialogContext, true)
                    : null,
                child: const Text('Rebalance'),
              ),
            ],
          );
        },
      ),
    );
    if (apply != true || !context.mounted) return;
    try {
      final limit = await context
          .read<AppProvider>()
          .adjustBudgetToAvailableBalance(
            periodType: 'weekly',
            safetyBuffer: safetyBuffer,
          );
      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          icon: const Icon(Icons.check_circle_rounded),
          title: const Text('Future periods rebalanced'),
          content: Text(
            'Starting ${weekRangeTitle(app.nextBudgetPeriod())}, full weeks receive ${money(limit)}. '
            'Your normal weekly limit remains ${money(weekly!.limit)}. The current period will not reduce the new allocation.',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Done'),
            ),
          ],
        ),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update the budget: $error')),
      );
    }
  }
}

class _PlannerRow extends StatelessWidget {
  const _PlannerRow({
    required this.label,
    required this.value,
    this.emphasized = false,
  });

  final String label;
  final String value;
  final bool emphasized;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Expanded(child: Text(label)),
        Text(
          value,
          style: TextStyle(
            fontWeight: emphasized ? FontWeight.w900 : FontWeight.w600,
            color: emphasized ? Theme.of(context).colorScheme.primary : null,
          ),
        ),
      ],
    ),
  );
}

class _WeeklyForecast extends StatelessWidget {
  const _WeeklyForecast({required this.app});

  final AppProvider app;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final weeks = List.generate(
      5,
      (index) => addBudgetPeriods(startOfWeek(now), 'weekly', index),
    );
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.insights_rounded, color: colorScheme.primary),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Budget recovery forecast',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'This period plus the next four are shown. Spread expenses and recovery allocations are included; bills are excluded.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            for (var index = 0; index < weeks.length; index++) ...[
              _ForecastWeek(
                label: weeks[index].day == 29
                    ? 'Month-end period'
                    : index == 0
                    ? 'This period'
                    : index == 1
                    ? 'Next period'
                    : weekRangeTitle(weeks[index]),
                dates: weekRangeTitle(weeks[index]),
                limit: app.budgetLimit('weekly', weeks[index]),
                committed: app.budgetCommitted('weekly', weeks[index]),
                rollover: app.budgetRollover('weekly', weeks[index]),
                recovery: app.budgetRecovery('weekly', weeks[index]),
                remaining: app.remainingBudget('weekly', weeks[index]),
              ),
              if (index != weeks.length - 1) const Divider(height: 22),
            ],
            if (app.remainingBudget('weekly', now) < 0) ...[
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: () => _recoveryDialog(context),
                icon: const Icon(Icons.call_split_rounded),
                label: const Text('Spread deficit across future weeks'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _recoveryDialog(BuildContext context) async {
    var installments = 4;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Plan budget recovery'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Your actual deficit stays visible this week. It will be divided across the next $installments budget periods.',
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<int>(
                initialValue: installments,
                decoration: const InputDecoration(
                  labelText: 'Recovery periods',
                ),
                items: const [2, 3, 4, 6, 8]
                    .map(
                      (value) => DropdownMenuItem(
                        value: value,
                        child: Text('$value periods'),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => installments = value);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Create plan'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final covered = await context.read<AppProvider>().spreadWeeklyDeficit(
      installments: installments,
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          covered > 0
              ? '${money(covered)} will be recovered across $installments periods.'
              : 'There is no deficit to spread.',
        ),
      ),
    );
  }
}

class _ForecastWeek extends StatelessWidget {
  const _ForecastWeek({
    required this.label,
    required this.dates,
    required this.limit,
    required this.committed,
    required this.rollover,
    required this.recovery,
    required this.remaining,
  });

  final String label;
  final String dates;
  final double limit;
  final double committed;
  final double rollover;
  final double recovery;
  final double remaining;

  @override
  Widget build(BuildContext context) {
    final negative = remaining < 0;
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(dates, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  money(remaining),
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: negative
                        ? Theme.of(context).colorScheme.error
                        : Theme.of(context).colorScheme.primary,
                  ),
                ),
                const Text('available', style: TextStyle(fontSize: 12)),
              ],
            ),
          ],
        ),
        const SizedBox(height: 7),
        Row(
          children: [
            Expanded(child: Text('Limit ${money(limit)}')),
            Text('Committed ${money(committed)}'),
          ],
        ),
        if (rollover > 0)
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              'Previous overage ${money(rollover)}',
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).colorScheme.error,
              ),
            ),
          ),
        if (recovery > 0)
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              'Recovery allocation ${money(recovery)}',
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).colorScheme.tertiary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
    );
  }
}
