import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/goal_model.dart';
import '../providers/app_provider.dart';
import '../utils/currency_formatter.dart';
import '../widgets/empty_state.dart';
import '../widgets/goal_progress_card.dart';
import 'add_goal_screen.dart';

class GoalsScreen extends StatelessWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final goals = context.watch<AppProvider>().goals;
    return Scaffold(
      appBar: AppBar(title: const Text('Savings goals')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AddGoalScreen()),
        ),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add goal'),
      ),
      body: goals.isEmpty
          ? const EmptyState(
              icon: Icons.flag_rounded,
              title: 'No goals yet',
              message: 'Start saving for something.',
            )
          : ListView.separated(
              padding: const EdgeInsets.all(18),
              itemCount: goals.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, index) => GoalProgressCard(
                goal: goals[index],
                onTap: () => _details(context, goals[index]),
              ),
            ),
    );
  }

  void _details(BuildContext context, GoalModel goal) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (_) => Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              goal.name,
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () {
                Navigator.pop(context);
                _addSavingsDialog(context, goal);
              },
              icon: const Icon(Icons.savings_rounded),
              label: const Text('Add savings'),
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => AddGoalScreen(goal: goal)),
                );
              },
              icon: const Icon(Icons.edit_rounded),
              label: const Text('Edit goal'),
            ),
            TextButton.icon(
              onPressed: () async {
                await context.read<AppProvider>().deleteGoal(goal.id!);
                if (context.mounted) Navigator.pop(context);
              },
              icon: const Icon(Icons.delete_rounded),
              label: const Text('Delete'),
            ),
          ],
        ),
      ),
    );
  }

  void _addSavingsDialog(BuildContext context, GoalModel goal) {
    final amount = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Add savings to ${goal.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Currently saved: ${money(goal.savedAmount)}'),
            const SizedBox(height: 12),
            TextField(
              controller: amount,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Amount to add',
                prefixText: 'PHP ',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final parsed = double.tryParse(amount.text);
              if (parsed == null || parsed <= 0) return;
              await context.read<AppProvider>().addSavingsToGoal(goal, parsed);
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }
}
