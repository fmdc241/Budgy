import 'package:flutter/material.dart';

import '../models/goal_model.dart';
import '../utils/currency_formatter.dart';
import '../utils/date_formatter.dart';

class GoalProgressCard extends StatelessWidget {
  const GoalProgressCard({super.key, required this.goal, this.onTap});

  final GoalModel goal;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final daysLeft = goal.deadline.difference(DateTime.now()).inDays;
    final status = goal.isCompleted
        ? 'Goal completed'
        : daysLeft <= 14
        ? 'Due soon'
        : 'Keep going';
    final color = goal.isCompleted
        ? Colors.green
        : daysLeft <= 14
        ? Colors.orange
        : Theme.of(context).colorScheme.primary;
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
                    child: Text(
                      goal.name,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(
                    '${(goal.progress * 100).round()}%',
                    style: TextStyle(color: color, fontWeight: FontWeight.w900),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              LinearProgressIndicator(
                value: goal.progress,
                color: color,
                minHeight: 9,
                borderRadius: BorderRadius.circular(99),
              ),
              const SizedBox(height: 10),
              Text(
                goal.isCompleted
                    ? status
                    : '${money(goal.targetAmount - goal.savedAmount)} left to go',
              ),
              Text(
                '${shortDate(goal.deadline)} · $status',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
