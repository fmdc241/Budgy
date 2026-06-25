import 'package:flutter/material.dart';

import '../models/budget_model.dart';
import '../utils/currency_formatter.dart';

class BudgetProgressCard extends StatelessWidget {
  const BudgetProgressCard({super.key, required this.budget, required this.spent, this.onTap});

  final BudgetModel budget;
  final double spent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final progress = budget.limit == 0 ? 0.0 : (spent / budget.limit).clamp(0.0, 1.0);
    final over = spent > budget.limit;
    final almost = progress >= .8 && !over;
    final color = over ? Colors.red : almost ? Colors.orange : Colors.green;
    final status = over ? 'Over budget' : almost ? 'Almost there' : 'On track';
    final remaining = budget.limit - spent;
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
                  Expanded(child: Text(budget.category, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800))),
                  Text(status, style: TextStyle(color: color, fontWeight: FontWeight.w800)),
                ],
              ),
              const SizedBox(height: 12),
              LinearProgressIndicator(value: progress, color: color, minHeight: 9, borderRadius: BorderRadius.circular(99)),
              const SizedBox(height: 10),
              Text(over ? 'You went over your budget.' : 'You still have ${money(remaining)} left.'),
            ],
          ),
        ),
      ),
    );
  }
}
