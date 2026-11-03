import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/transaction_model.dart';
import '../providers/app_provider.dart';
import '../utils/constants.dart';
import '../utils/currency_formatter.dart';
import '../utils/date_formatter.dart';
import '../widgets/empty_state.dart';
import '../widgets/transaction_tile.dart';
import 'add_transaction_screen.dart';
import 'transfer_screen.dart';

enum _DateFilter { thisMonth, lastMonth, selectedMonth, allTime }

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  String query = '';
  String type = 'all';
  String? category;
  int? walletId;
  _DateFilter dateFilter = _DateFilter.thisMonth;
  DateTime selectedMonth = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final items = app.transactions.where(_matchesFilters).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    final income = items
        .where((tx) => tx.isIncome)
        .fold(0.0, (sum, tx) => sum + tx.amount);
    final expenses = items
        .where((tx) => tx.isExpense)
        .fold(0.0, (sum, tx) => sum + tx.amount);
    final extraFilterCount = [
      type != 'all',
      category != null,
      walletId != null,
    ].where((active) => active).length;

    return Scaffold(
      appBar: AppBar(title: const Text('Transactions')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddOptions,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 100),
        children: [
          TextField(
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search_rounded),
              hintText: 'Search transactions',
              suffixIcon: query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      onPressed: () => setState(() => query = ''),
                      icon: const Icon(Icons.close_rounded),
                    ),
            ),
            onChanged: (value) => setState(() => query = value),
          ),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _PeriodChip(
                  label: 'This month',
                  selected: dateFilter == _DateFilter.thisMonth,
                  onSelected: () => _setDateFilter(_DateFilter.thisMonth),
                ),
                _PeriodChip(
                  label: 'Last month',
                  selected: dateFilter == _DateFilter.lastMonth,
                  onSelected: () => _setDateFilter(_DateFilter.lastMonth),
                ),
                _PeriodChip(
                  label: dateFilter == _DateFilter.selectedMonth
                      ? monthTitle(selectedMonth)
                      : 'Choose month',
                  icon: Icons.calendar_month_rounded,
                  selected: dateFilter == _DateFilter.selectedMonth,
                  onSelected: _pickMonth,
                ),
                _PeriodChip(
                  label: 'All time',
                  selected: dateFilter == _DateFilter.allTime,
                  onSelected: () => _setDateFilter(_DateFilter.allTime),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: () => _showMoreFilters(app),
                icon: const Icon(Icons.tune_rounded),
                label: Text(
                  extraFilterCount == 0
                      ? 'More filters'
                      : 'Filters ($extraFilterCount)',
                ),
              ),
              if (extraFilterCount > 0) ...[
                const SizedBox(width: 8),
                TextButton(
                  onPressed: () => setState(() {
                    type = 'all';
                    category = null;
                    walletId = null;
                  }),
                  child: const Text('Clear'),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _periodLabel,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      _Total(
                        label: 'Income',
                        value: income,
                        color: Colors.green,
                      ),
                      _Total(
                        label: 'Expenses',
                        value: expenses,
                        color: Colors.red,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${items.length} ${items.length == 1 ? 'transaction' : 'transactions'}',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              Text(
                'Newest first',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (items.isEmpty)
            const EmptyState(
              icon: Icons.filter_alt_off_rounded,
              title: 'No matching transactions',
              message: 'Try another month or clear the extra filters.',
            )
          else
            ...items.map(
              (tx) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: TransactionTile(
                  transaction: tx,
                  onTap: () => _details(context, tx),
                ),
              ),
            ),
        ],
      ),
    );
  }

  bool _matchesFilters(TransactionModel tx) {
    final normalizedQuery = query.trim().toLowerCase();
    final matchesText =
        normalizedQuery.isEmpty ||
        tx.note.toLowerCase().contains(normalizedQuery) ||
        tx.category.toLowerCase().contains(normalizedQuery) ||
        tx.walletName.toLowerCase().contains(normalizedQuery);
    return matchesText &&
        _matchesDate(tx.date) &&
        (type == 'all' || tx.type == type) &&
        (category == null || tx.category == category) &&
        (walletId == null || tx.walletId == walletId);
  }

  bool _matchesDate(DateTime date) {
    if (dateFilter == _DateFilter.allTime) return true;
    final now = DateTime.now();
    final target = switch (dateFilter) {
      _DateFilter.thisMonth => now,
      _DateFilter.lastMonth => DateTime(now.year, now.month - 1),
      _DateFilter.selectedMonth => selectedMonth,
      _DateFilter.allTime => now,
    };
    return date.year == target.year && date.month == target.month;
  }

  String get _periodLabel {
    final now = DateTime.now();
    return switch (dateFilter) {
      _DateFilter.thisMonth => monthTitle(now),
      _DateFilter.lastMonth => monthTitle(DateTime(now.year, now.month - 1)),
      _DateFilter.selectedMonth => monthTitle(selectedMonth),
      _DateFilter.allTime => 'All time',
    };
  }

  void _setDateFilter(_DateFilter value) => setState(() => dateFilter = value);

  Future<void> _pickMonth() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedMonth,
      firstDate: DateTime(2000),
      lastDate: DateTime(DateTime.now().year + 10, 12, 31),
      helpText: 'Choose any day in the month',
    );
    if (picked == null || !mounted) return;
    setState(() {
      selectedMonth = DateTime(picked.year, picked.month);
      dateFilter = _DateFilter.selectedMonth;
    });
  }

  Future<void> _showAddOptions() async {
    final screen = await showModalBottomSheet<Widget>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'What would you like to add?',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const CircleAvatar(
                  child: Icon(Icons.arrow_upward_rounded),
                ),
                title: const Text('Expense'),
                subtitle: const Text('Money you spent'),
                onTap: () => Navigator.pop(
                  sheetContext,
                  const AddTransactionScreen(initialType: 'expense'),
                ),
              ),
              ListTile(
                leading: const CircleAvatar(
                  child: Icon(Icons.arrow_downward_rounded),
                ),
                title: const Text('Income'),
                subtitle: const Text('Money you received'),
                onTap: () => Navigator.pop(
                  sheetContext,
                  const AddTransactionScreen(initialType: 'income'),
                ),
              ),
              ListTile(
                leading: const CircleAvatar(child: Icon(Icons.savings_rounded)),
                title: const Text('Save or transfer money'),
                subtitle: const Text('Move money without recording an expense'),
                onTap: () =>
                    Navigator.pop(sheetContext, const TransferScreen()),
              ),
            ],
          ),
        ),
      ),
    );
    if (screen != null && mounted) {
      await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    }
  }

  Future<void> _showMoreFilters(AppProvider app) async {
    var nextType = type;
    var nextCategory = category;
    var nextWalletId = walletId;
    final apply = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              18,
              0,
              18,
              18 + MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'More filters',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 18),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'all', label: Text('All')),
                    ButtonSegment(value: 'income', label: Text('Income')),
                    ButtonSegment(value: 'expense', label: Text('Expense')),
                    ButtonSegment(value: 'transfer', label: Text('Transfer')),
                  ],
                  selected: {nextType},
                  onSelectionChanged: (value) =>
                      setSheetState(() => nextType = value.first),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String?>(
                  initialValue: nextCategory,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('All categories'),
                    ),
                    ...categories.map(
                      (item) =>
                          DropdownMenuItem(value: item, child: Text(item)),
                    ),
                  ],
                  onChanged: (value) =>
                      setSheetState(() => nextCategory = value),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<int?>(
                  initialValue: nextWalletId,
                  decoration: const InputDecoration(labelText: 'Wallet'),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('All wallets'),
                    ),
                    ...app.wallets.map(
                      (wallet) => DropdownMenuItem(
                        value: wallet.id,
                        child: Text(wallet.name),
                      ),
                    ),
                  ],
                  onChanged: (value) =>
                      setSheetState(() => nextWalletId = value),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: () => Navigator.pop(sheetContext, true),
                  child: const Text('Apply filters'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (apply == true && mounted) {
      setState(() {
        type = nextType;
        category = nextCategory;
        walletId = nextWalletId;
      });
    }
  }

  void _details(BuildContext context, TransactionModel tx) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                tx.note.isEmpty ? tx.category : tx.note,
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 8),
              Text('${tx.walletName} · ${tx.category} · ${tx.type}'),
              const SizedBox(height: 18),
              if (!tx.isAdjustment)
                FilledButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => tx.isTransfer
                            ? TransferScreen(transfer: tx)
                            : AddTransactionScreen(transaction: tx),
                      ),
                    );
                  },
                  icon: const Icon(Icons.edit_rounded),
                  label: const Text('Edit transaction'),
                ),
              TextButton.icon(
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (_) => AlertDialog(
                      title: const Text('Delete transaction?'),
                      content: const Text('This cannot be undone.'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text('Cancel'),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: const Text('Delete'),
                        ),
                      ],
                    ),
                  );
                  if (ok == true && context.mounted) {
                    await context.read<AppProvider>().deleteTransaction(tx.id!);
                    if (context.mounted) Navigator.pop(context);
                  }
                },
                icon: const Icon(Icons.delete_rounded),
                label: const Text('Delete'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PeriodChip extends StatelessWidget {
  const _PeriodChip({
    required this.label,
    required this.selected,
    required this.onSelected,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: ChoiceChip(
      avatar: icon == null ? null : Icon(icon, size: 18),
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
    ),
  );
}

class _Total extends StatelessWidget {
  const _Total({required this.label, required this.value, required this.color});

  final String label;
  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            money(value),
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    ),
  );
}
