import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/goal_model.dart';
import '../models/wallet_model.dart';
import '../providers/app_provider.dart';

class AddGoalScreen extends StatefulWidget {
  const AddGoalScreen({super.key, this.goal});
  final GoalModel? goal;

  @override
  State<AddGoalScreen> createState() => _AddGoalScreenState();
}

class _AddGoalScreenState extends State<AddGoalScreen> {
  final formKey = GlobalKey<FormState>();
  final name = TextEditingController();
  final target = TextEditingController();
  final saved = TextEditingController();
  final notes = TextEditingController();
  DateTime deadline = DateTime.now().add(const Duration(days: 90));
  WalletModel? wallet;

  @override
  void initState() {
    super.initState();
    final goal = widget.goal;
    name.text = goal?.name ?? '';
    target.text = goal == null ? '' : goal.targetAmount.toStringAsFixed(2);
    saved.text = goal == null ? '0' : goal.savedAmount.toStringAsFixed(2);
    notes.text = goal?.notes ?? '';
    deadline = goal?.deadline ?? deadline;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final goal = widget.goal;
    if (goal != null && wallet == null) {
      wallet = context
          .read<AppProvider>()
          .wallets
          .where((w) => w.id == goal.walletId)
          .firstOrNull;
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.goal == null ? 'Add goal' : 'Edit goal'),
      ),
      body: Form(
        key: formKey,
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            TextFormField(
              controller: name,
              decoration: const InputDecoration(labelText: 'Goal name'),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Add a goal name.' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: target,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Target amount',
                prefixText: '₱ ',
              ),
              validator: _amountValidator,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: saved,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Saved amount',
                prefixText: '₱ ',
              ),
              validator: _zeroValidator,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<WalletModel?>(
              value: wallet,
              items: [
                const DropdownMenuItem<WalletModel?>(
                  value: null,
                  child: Text('No linked wallet'),
                ),
                ...app.wallets.map(
                  (w) => DropdownMenuItem(value: w, child: Text(w.name)),
                ),
              ],
              decoration: const InputDecoration(labelText: 'Linked wallet'),
              onChanged: (value) => setState(() => wallet = value),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: notes,
              decoration: const InputDecoration(labelText: 'Notes'),
            ),
            const SizedBox(height: 12),
            ListTile(
              tileColor: Theme.of(
                context,
              ).colorScheme.surfaceContainerHighest.withValues(alpha: .45),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              leading: const Icon(Icons.event_rounded),
              title: Text(
                'Deadline: ${deadline.month}/${deadline.day}/${deadline.year}',
              ),
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  firstDate: DateTime.now(),
                  lastDate: DateTime(2100),
                  initialDate: deadline,
                );
                if (picked != null) setState(() => deadline = picked);
              },
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.check_rounded),
              label: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  String? _amountValidator(String? value) {
    final parsed = double.tryParse(value ?? '');
    if (parsed == null || parsed <= 0) {
      return 'Amount should be more than zero.';
    }
    return null;
  }

  String? _zeroValidator(String? value) {
    final parsed = double.tryParse(value ?? '');
    if (parsed == null || parsed < 0) return 'Enter an amount.';
    return null;
  }

  Future<void> _save() async {
    if (!formKey.currentState!.validate()) return;
    await context.read<AppProvider>().saveGoal(
      GoalModel(
        id: widget.goal?.id,
        name: name.text.trim(),
        targetAmount: double.parse(target.text),
        savedAmount: double.parse(saved.text),
        deadline: deadline,
        walletId: wallet?.id,
        walletName: wallet?.name,
        notes: notes.text.trim(),
      ),
    );
    if (mounted) Navigator.pop(context);
  }
}
