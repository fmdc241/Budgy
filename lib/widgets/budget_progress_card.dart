import 'package:flutter/material.dart';

import '../models/budget_model.dart';
import '../utils/currency_formatter.dart';

class BudgetProgressCard extends StatelessWidget {
  BudgetProgressCard({
    super.key,
    required this.budget,
    required this.spent,
    double? periodLimit,
    this.rolloverOverage = 0,
    this.recoveryAllocation = 0,
    this.onTap,
  }) : periodLimit = periodLimit ?? budget.limit;

  final BudgetModel budget;
  final double spent;
  final double periodLimit;
  final double rolloverOverage;
  final double recoveryAllocation;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final used = spent + rolloverOverage + recoveryAllocation;
    final progress = periodLimit == 0
        ? 0.0
        : (used / periodLimit).clamp(0.0, 1.0);
    final remaining = periodLimit - used;
    final over = remaining < 0;
    final almost = progress >= .8 && !over;
    final color = over
        ? Colors.red
        : almost
        ? Colors.orange
        : Colors.green;
    final status = over
        ? 'Over budget'
        : almost
        ? 'Almost there'
        : 'On track';
    final rolloverText = rolloverOverage > 0
        ? '${money(rolloverOverage)} deducted from last period overspending. '
        : '';
    final recoveryText = recoveryAllocation > 0
        ? '${money(recoveryAllocation)} reserved for budget recovery. '
        : '';

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          budget.category ?? 'All expenses',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        Text(
                          budget.isRecurring
                              ? budget.isWeekly
                                    ? 'Resets from the 1st every month'
                                    : 'Resets on the 1st'
                              : budget.isWeekly
                              ? 'This budget period only'
                              : 'This month only',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Text(
                    status,
                    style: TextStyle(color: color, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              LinearProgressIndicator(
                value: progress,
                color: color,
                minHeight: 9,
                borderRadius: BorderRadius.circular(99),
              ),
              const SizedBox(height: 10),
              Text(
                over
                    ? '$rolloverText${recoveryText}Over budget by ${money(remaining.abs())}.'
                    : '$rolloverText${recoveryText}You still have ${money(remaining)} left.',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
