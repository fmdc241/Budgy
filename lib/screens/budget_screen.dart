import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/budget_model.dart';
import '../providers/app_provider.dart';
import '../utils/constants.dart';
import '../utils/date_formatter.dart';
import '../widgets/budget_progress_card.dart';
import '../widgets/empty_state.dart';

class BudgetScreen extends StatelessWidget {
  const BudgetScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final current = app.budgets.where((b) => b.month == monthKey(DateTime.now())).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Budget')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _budgetDialog(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add budget'),
      ),
      body: current.isEmpty
          ? const EmptyState(icon: Icons.pie_chart_rounded, title: 'No budget set', message: 'Set a budget to keep your spending in check.')
          : ListView.separated(
              padding: const EdgeInsets.all(18),
              itemCount: current.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, index) {
                final budget = current[index];
                return BudgetProgressCard(
                  budget: budget,
                  spent: app.spentFor(budget.category, budget.month),
                  onTap: () => _budgetDialog(context, budget),
                );
              },
            ),
    );
  }

  void _budgetDialog(BuildContext context, [BudgetModel? budget]) {
    String? category = budget?.category;
    final limit = TextEditingController(text: budget == null ? '' : budget.limit.toStringAsFixed(2));
    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(budget == null ? 'Add budget' : 'Edit budget'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: category,
                items: categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                decoration: const InputDecoration(labelText: 'Category'),
                onChanged: (value) => setState(() => category = value),
              ),
              const SizedBox(height: 12),
              TextField(controller: limit, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Monthly limit', prefixText: '₱ ')),
            ],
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
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            FilledButton(
              onPressed: () async {
                final parsed = double.tryParse(limit.text);
                if (category == null || parsed == null || parsed <= 0) return;
                await context.read<AppProvider>().saveBudget(BudgetModel(id: budget?.id, category: category!, month: monthKey(DateTime.now()), limit: parsed));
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
