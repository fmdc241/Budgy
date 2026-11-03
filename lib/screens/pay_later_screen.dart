import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/pay_later_model.dart';
import '../models/wallet_model.dart';
import '../providers/app_provider.dart';
import '../utils/currency_formatter.dart';
import '../widgets/empty_state.dart';

class PayLaterScreen extends StatelessWidget {
  const PayLaterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    if (app.payLaterPlans.isEmpty) {
      return const EmptyState(
        icon: Icons.payments_outlined,
        title: 'No PayLater plans',
        message:
            'Tap Add PayLater to track installments without treating the full purchase as paid today.',
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 100),
      children: [
        Card(
          child: ListTile(
            leading: const CircleAvatar(
              child: Icon(Icons.account_balance_wallet_outlined),
            ),
            title: const Text('Total PayLater outstanding'),
            subtitle: Text(
              '${money(app.totalReservedPayLater)} reserved for this month',
            ),
            trailing: Text(
              money(app.totalPayLaterOutstanding),
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
        ),
        const SizedBox(height: 10),
        ...app.payLaterPlans.map((plan) => _PlanCard(plan: plan)),
      ],
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.plan});
  final PayLaterModel plan;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final installments = app.installmentsForPlan(plan.id!);
    final paid = installments.where((item) => item.isPaid).length;
    final next = installments.where((item) => !item.isPaid).firstOrNull;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: CircleAvatar(
          child: Icon(
            plan.isActive ? Icons.schedule_rounded : Icons.pause_rounded,
          ),
        ),
        title: Text(
          '${plan.provider} · ${plan.item}',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        subtitle: Text(
          '$paid/${plan.installmentCount} paid · ${money(app.outstandingForPayLater(plan.id!))} left'
          '${next == null ? '' : '\nNext: ${_date(next.dueDate)} · ${money(next.amount)}'}'
          '${plan.isActive ? '' : '\nAutomatic payment paused'}',
        ),
        isThreeLine: next != null || !plan.isActive,
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => _details(context, plan, installments),
      ),
    );
  }

  void _details(
    BuildContext context,
    PayLaterModel plan,
    List<PayLaterInstallment> installments,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
          child: ListView(
            shrinkWrap: true,
            children: [
              Text(
                '${plan.provider} · ${plan.item}',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
              ),
              Text(
                'Purchase ${money(plan.principal)} + fees ${money(plan.fees)} = ${money(plan.totalRepayable)}',
              ),
              const SizedBox(height: 12),
              ...installments.map(
                (item) => ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    item.isPaid
                        ? Icons.check_circle_rounded
                        : Icons.schedule_rounded,
                  ),
                  title: Text(
                    'Installment ${item.number} · ${money(item.amount)}',
                  ),
                  subtitle: Text(
                    '${_date(item.dueDate)}${item.isPaid ? ' · Paid' : ''}',
                  ),
                ),
              ),
              if (installments.any((item) => !item.isPaid))
                FilledButton.icon(
                  onPressed: () async {
                    await context
                        .read<AppProvider>()
                        .payNextPayLaterInstallment(plan.id!);
                    if (context.mounted) Navigator.pop(context);
                  },
                  icon: const Icon(Icons.payments_rounded),
                  label: const Text('Pay next installment now'),
                ),
              OutlinedButton.icon(
                onPressed: () async {
                  await context.read<AppProvider>().setPayLaterActive(
                    plan.id!,
                    !plan.isActive,
                  );
                  if (context.mounted) Navigator.pop(context);
                },
                icon: Icon(
                  plan.isActive
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                ),
                label: Text(
                  plan.isActive
                      ? 'Pause automatic payment'
                      : 'Resume automatic payment',
                ),
              ),
              TextButton.icon(
                onPressed: () async {
                  await context.read<AppProvider>().deletePayLater(plan.id!);
                  if (context.mounted) Navigator.pop(context);
                },
                icon: const Icon(Icons.delete_outline_rounded),
                label: const Text('Delete plan (keeps posted expenses)'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> showPayLaterDialog(BuildContext context) async {
  final app = context.read<AppProvider>();
  final provider = TextEditingController();
  final item = TextEditingController();
  final principal = TextEditingController();
  final fees = TextEditingController(text: '0');
  var count = 3;
  var firstDue = DateTime.now().add(const Duration(days: 7));
  WalletModel? wallet = app.wallets
      .where((w) => !app.isSavingsWallet(w))
      .firstOrNull;

  await showDialog(
    context: context,
    builder: (_) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: const Text('Add PayLater plan'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: provider,
                decoration: const InputDecoration(
                  labelText: 'Provider (e.g. SPayLater)',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: item,
                decoration: const InputDecoration(labelText: 'Item or purpose'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: principal,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Purchase price',
                  prefixText: 'PHP ',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: fees,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Total fees / interest',
                  prefixText: 'PHP ',
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<int>(
                initialValue: count,
                decoration: const InputDecoration(
                  labelText: 'Number of monthly installments',
                ),
                items: [1, 2, 3, 4, 6, 9, 12, 18, 24]
                    .map(
                      (n) => DropdownMenuItem(
                        value: n,
                        child: Text('$n installment${n == 1 ? '' : 's'}'),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => count = value);
                },
              ),
              const SizedBox(height: 10),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('First due date'),
                subtitle: Text(_date(firstDue)),
                trailing: const Icon(Icons.calendar_month_rounded),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: firstDue,
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2100),
                  );
                  if (picked != null) setState(() => firstDue = picked);
                },
              ),
              DropdownButtonFormField<WalletModel>(
                initialValue: wallet,
                decoration: const InputDecoration(
                  labelText: 'Wallet to deduct from',
                ),
                items: app.wallets
                    .where((w) => !app.isSavingsWallet(w))
                    .map((w) => DropdownMenuItem(value: w, child: Text(w.name)))
                    .toList(),
                onChanged: (value) => setState(() => wallet = value),
              ),
              const SizedBox(height: 8),
              const Text(
                'The full total becomes outstanding. Only installments due this month are reserved; each payment becomes an expense on its due date.',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final price = double.tryParse(principal.text);
              final fee = double.tryParse(fees.text) ?? 0;
              if (provider.text.trim().isEmpty ||
                  item.text.trim().isEmpty ||
                  price == null ||
                  price <= 0 ||
                  fee < 0 ||
                  wallet == null) {
                return;
              }
              await context.read<AppProvider>().savePayLater(
                PayLaterModel(
                  provider: provider.text.trim(),
                  item: item.text.trim(),
                  principal: price,
                  fees: fee,
                  installmentCount: count,
                  firstDueDate: firstDue,
                  walletId: wallet!.id!,
                  walletName: wallet!.name,
                  createdAt: DateTime.now(),
                ),
              );
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Create plan'),
          ),
        ],
      ),
    ),
  );
}

String _date(DateTime date) => '${date.month}/${date.day}/${date.year}';
