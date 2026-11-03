import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/transaction_model.dart';
import '../models/wallet_model.dart';
import '../providers/app_provider.dart';
import '../utils/constants.dart';
import '../widgets/amount_calculator_sheet.dart';

class AddTransactionScreen extends StatefulWidget {
  const AddTransactionScreen({
    super.key,
    this.transaction,
    this.initialType = 'expense',
    this.quickEntry = false,
  });

  final TransactionModel? transaction;
  final String initialType;
  final bool quickEntry;

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final formKey = GlobalKey<FormState>();
  final amount = TextEditingController();
  final note = TextEditingController();
  late String type;
  String? category;
  WalletModel? wallet;
  DateTime date = DateTime.now();
  bool excludeFromBudget = false;
  String budgetTreatment = 'full';
  String budgetSpreadType = 'weekly';
  final budgetInstallments = TextEditingController(text: '2');

  @override
  void initState() {
    super.initState();
    final tx = widget.transaction;
    type = tx?.type ?? widget.initialType;
    amount.text = tx == null ? '' : tx.amount.toStringAsFixed(2);
    note.text = tx?.note ?? '';
    category = tx?.category;
    date = tx?.date ?? DateTime.now();
    excludeFromBudget = tx?.excludeFromBudget ?? false;
    budgetTreatment = excludeFromBudget
        ? 'exclude'
        : (tx?.isBudgetSpread ?? false)
        ? 'spread'
        : 'full';
    budgetSpreadType = tx?.budgetSpreadType ?? 'weekly';
    budgetInstallments.text = (tx?.budgetInstallments ?? 2).toString();
  }

  @override
  void dispose() {
    amount.dispose();
    note.dispose();
    budgetInstallments.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final app = context.read<AppProvider>();
    if (wallet == null && app.wallets.isNotEmpty) {
      final tx = widget.transaction;
      wallet = tx == null
          ? app.wallets.first
          : app.wallets.where((w) => w.id == tx.walletId).firstOrNull;
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.transaction == null
              ? (type == 'income' ? 'Add income' : 'Add expense')
              : 'Edit transaction',
        ),
      ),
      body: Form(
        key: formKey,
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(
                  value: 'income',
                  label: Text('Income'),
                  icon: Icon(Icons.arrow_downward_rounded),
                ),
                ButtonSegment(
                  value: 'expense',
                  label: Text('Expense'),
                  icon: Icon(Icons.arrow_upward_rounded),
                ),
              ],
              selected: {type},
              onSelectionChanged: (value) => setState(() {
                type = value.first;
                if (type == 'income') {
                  excludeFromBudget = false;
                  budgetTreatment = 'full';
                }
              }),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: amount,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: 'Amount',
                prefixText: 'PHP ',
                suffixIcon: IconButton(
                  tooltip: 'Open calculator',
                  icon: const Icon(Icons.calculate_rounded),
                  onPressed: _openCalculator,
                ),
              ),
              validator: (value) {
                final parsed = double.tryParse(value ?? '');
                if (value == null || value.trim().isEmpty) {
                  return 'Enter an amount.';
                }
                if (parsed == null || parsed <= 0) {
                  return 'Amount should be more than zero.';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: category,
              items: categories
                  .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                  .toList(),
              decoration: const InputDecoration(labelText: 'Category'),
              validator: (value) => value == null ? 'Choose a category.' : null,
              onChanged: (value) => setState(() => category = value),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<WalletModel>(
              value: wallet,
              items: app.wallets
                  .map((w) => DropdownMenuItem(value: w, child: Text(w.name)))
                  .toList(),
              decoration: const InputDecoration(labelText: 'Wallet'),
              validator: (value) => value == null ? 'Choose a wallet.' : null,
              onChanged: (value) => setState(() => wallet = value),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: note,
              decoration: const InputDecoration(labelText: 'Note'),
            ),
            if (type == 'expense') ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: budgetTreatment,
                decoration: const InputDecoration(labelText: 'Budget impact'),
                items: const [
                  DropdownMenuItem(
                    value: 'full',
                    child: Text('Count the full expense now'),
                  ),
                  DropdownMenuItem(
                    value: 'spread',
                    child: Text('Spread across budget periods'),
                  ),
                  DropdownMenuItem(
                    value: 'exclude',
                    child: Text('Exclude from budget'),
                  ),
                ],
                onChanged: (value) => setState(() {
                  budgetTreatment = value ?? 'full';
                  excludeFromBudget = budgetTreatment == 'exclude';
                }),
              ),
              if (budgetTreatment == 'spread') ...[
                const SizedBox(height: 12),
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
                  selected: {budgetSpreadType},
                  onSelectionChanged: (value) =>
                      setState(() => budgetSpreadType = value.first),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: budgetInstallments,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Number of budget installments',
                    helperText:
                        'The wallet is still charged the full amount now.',
                  ),
                  validator: (value) {
                    if (type != 'expense' || budgetTreatment != 'spread') {
                      return null;
                    }
                    final parsed = int.tryParse(value ?? '');
                    if (parsed == null || parsed < 2 || parsed > 120) {
                      return 'Enter between 2 and 120 installments.';
                    }
                    return null;
                  },
                ),
              ],
            ],
            const SizedBox(height: 12),
            ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              tileColor: Theme.of(
                context,
              ).colorScheme.surfaceContainerHighest.withValues(alpha: .45),
              leading: const Icon(Icons.calendar_today_rounded),
              title: Text('${date.month}/${date.day}/${date.year}'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2100),
                  initialDate: date,
                );
                if (picked != null) setState(() => date = picked);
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

  Future<void> _openCalculator() async {
    final calculated = await showAmountCalculator(
      context,
      initialValue: double.tryParse(amount.text),
    );
    if (calculated == null || !mounted) return;
    amount.text = calculated.toStringAsFixed(2);
    formKey.currentState?.validate();
  }

  Future<void> _save() async {
    if (!formKey.currentState!.validate() ||
        wallet == null ||
        category == null) {
      return;
    }
    final tx = TransactionModel(
      id: widget.transaction?.id,
      amount: double.parse(amount.text),
      type: type,
      category: category!,
      walletId: wallet!.id!,
      walletName: wallet!.name,
      note: note.text.trim(),
      date: date,
      excludeFromBudget: type == 'expense' && budgetTreatment == 'exclude',
      budgetSpreadType: type == 'expense' && budgetTreatment == 'spread'
          ? budgetSpreadType
          : null,
      budgetInstallments: type == 'expense' && budgetTreatment == 'spread'
          ? int.parse(budgetInstallments.text)
          : 1,
    );
    await context.read<AppProvider>().saveTransaction(tx);
    if (!mounted) return;
    if (widget.quickEntry) {
      setState(() {
        amount.clear();
        note.clear();
        category = null;
        date = DateTime.now();
        excludeFromBudget = false;
        budgetTreatment = 'full';
        budgetSpreadType = 'weekly';
        budgetInstallments.text = '2';
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Expense saved'),
            behavior: SnackBarBehavior.floating,
            duration: Duration(seconds: 2),
          ),
        );
      return;
    }
    Navigator.pop(context);
  }
}
