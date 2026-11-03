import 'package:flutter_test/flutter_test.dart';

import 'package:budgy/models/budget_model.dart';
import 'package:budgy/models/bill_model.dart';
import 'package:budgy/models/audit_entry.dart';
import 'package:budgy/models/transaction_model.dart';
import 'package:budgy/models/recurring_rule.dart';
import 'package:budgy/models/wallet_model.dart';
import 'package:budgy/providers/app_provider.dart';
import 'package:budgy/services/notification_service.dart';
import 'package:budgy/utils/date_formatter.dart';

void main() {
  group('budget periods', () {
    test('weekly periods start on month day 1 then align to Mondays', () {
      expect(weekKey(DateTime(2026, 6, 22)), '2026-06-22');
      expect(weekKey(DateTime(2026, 6, 28)), '2026-06-22');
      expect(weekKey(DateTime(2026, 6, 29)), '2026-06-29');
      expect(weekKey(DateTime(2026, 7, 1)), '2026-07-01');
      expect(weekKey(DateTime(2026, 7, 5)), '2026-07-01');
      expect(weekKey(DateTime(2026, 7, 6)), '2026-07-06');
      expect(weekKey(DateTime(2026, 7, 12)), '2026-07-06');
      expect(weekKey(DateTime(2026, 9, 1)), '2026-09-01');
      expect(weekKey(DateTime(2026, 9, 6)), '2026-09-01');
      expect(weekKey(DateTime(2026, 9, 7)), '2026-09-07');
      expect(weekKey(DateTime(2026, 9, 14)), '2026-09-14');
      expect(weekRangeTitle(DateTime(2026, 9, 1)), 'Sep 1–6');
      expect(weekRangeTitle(DateTime(2026, 9, 14)), 'Sep 14–20');
      expect(weekKey(DateTime(2026, 10, 1)), '2026-10-01');
      expect(weekKey(DateTime(2026, 10, 4)), '2026-10-01');
      expect(weekKey(DateTime(2026, 10, 5)), '2026-10-05');
      expect(weekRangeTitle(DateTime(2026, 10, 1)), 'Oct 1–4');
      expect(weekRangeTitle(DateTime(2026, 10, 5)), 'Oct 5–11');
      expect(weekRangeTitle(DateTime(2026, 6, 29)), 'Jun 29–30');
      expect(
        addBudgetPeriods(DateTime(2026, 6, 29), 'weekly', 1),
        DateTime(2026, 7, 1),
      );
    });

    test('overall weekly budget includes every expense in that week', () {
      final app = AppProvider();
      app.transactions = [
        _expense(100, 'Food', DateTime(2026, 6, 22)),
        _expense(50, 'Transport', DateTime(2026, 6, 28)),
        _expense(75, 'Food', DateTime(2026, 6, 29)),
        _income(500, DateTime(2026, 6, 23)),
      ];
      final budget = BudgetModel(
        category: null,
        periodType: 'weekly',
        periodKey: '2026-06-22',
        isRecurring: true,
        limit: 1000,
      );

      expect(app.spentForBudget(budget, DateTime(2026, 6, 25)), 150);
      expect(app.spentForBudget(budget, DateTime(2026, 6, 29)), 75);
    });

    test('category monthly budget includes only matching expenses', () {
      final app = AppProvider();
      app.transactions = [
        _expense(100, 'Food', DateTime(2026, 6, 2)),
        _expense(50, 'Transport', DateTime(2026, 6, 3)),
        _expense(75, 'Food', DateTime(2026, 7, 1)),
      ];
      final budget = BudgetModel(
        category: 'Food',
        periodType: 'monthly',
        periodKey: '2026-06',
        isRecurring: true,
        limit: 1000,
      );

      expect(app.spentForBudget(budget, DateTime(2026, 6, 15)), 100);
      expect(app.spentForBudget(budget, DateTime(2026, 7, 15)), 75);
    });

    test('one-time budget is active only in its saved period', () {
      final app = AppProvider();
      final budget = BudgetModel(
        category: null,
        periodType: 'weekly',
        periodKey: '2026-06-22',
        limit: 1000,
      );

      expect(app.isBudgetActive(budget, DateTime(2026, 6, 25)), isTrue);
      expect(app.isBudgetActive(budget, DateTime(2026, 6, 29)), isFalse);
    });

    test('monthly total follows weekly budget when both are set', () {
      final app = AppProvider();
      app.budgets = [
        BudgetModel(
          category: null,
          periodType: 'weekly',
          periodKey: '2026-06-22',
          isRecurring: true,
          limit: 500,
        ),
        BudgetModel(
          category: null,
          periodType: 'monthly',
          periodKey: '2026-06',
          isRecurring: true,
          limit: 2000,
        ),
      ];
      app.transactions = [
        _expense(100, 'Food', DateTime(2026, 6, 23)),
        _expense(50, 'Transport', DateTime(2026, 6, 2)),
      ];

      expect(app.remainingBudget('weekly', DateTime(2026, 6, 25)), 400);
      expect(
        app.remainingBudget('monthly', DateTime(2026, 6, 25)),
        closeTo(1992.86, 0.01),
      );
      expect(app.hasActiveBudget('weekly', DateTime(2026, 6, 25)), isTrue);
      expect(app.hasActiveBudget('monthly', DateTime(2026, 6, 25)), isTrue);
    });

    test('weekly recurring budget deducts previous overage', () {
      final app = AppProvider();
      final budget = BudgetModel(
        category: null,
        periodType: 'weekly',
        periodKey: '2026-06-08',
        isRecurring: true,
        limit: 500,
      );
      app.budgets = [budget];
      app.transactions = [
        _expense(650, 'Food', DateTime(2026, 6, 9)),
        _expense(100, 'Food', DateTime(2026, 6, 16)),
      ];

      expect(app.rolloverOverageForBudget(budget, DateTime(2026, 6, 16)), 150);
      expect(app.effectiveBudgetLimit(budget, DateTime(2026, 6, 16)), 350);
      expect(app.remainingBudget('weekly', DateTime(2026, 6, 16)), 250);
    });

    test('weekly recurring budget carries overage until recovered', () {
      final app = AppProvider();
      final budget = BudgetModel(
        category: null,
        periodType: 'weekly',
        periodKey: '2026-08-31',
        isRecurring: true,
        limit: 2000,
      );
      app.budgets = [budget];
      app.transactions = [
        _expense(3158, 'Food', DateTime(2026, 9, 7)),
        _expense(3154, 'Food', DateTime(2026, 9, 14)),
      ];

      expect(app.rolloverOverageForBudget(budget, DateTime(2026, 9, 14)), 1158);
      expect(app.remainingBudget('weekly', DateTime(2026, 9, 14)), -2312);
      expect(app.rolloverOverageForBudget(budget, DateTime(2026, 9, 21)), 2312);
      expect(app.remainingBudget('weekly', DateTime(2026, 9, 21)), -312);
      expect(
        app.remainingBudget('weekly', DateTime(2026, 9, 28)),
        closeTo(545.14, 0.01),
      );
    });

    test('recovery plan spreads a deficit across future budget periods', () {
      final app = AppProvider();
      final budget = BudgetModel(
        category: null,
        periodType: 'weekly',
        periodKey: '2026-09-07',
        isRecurring: true,
        limit: 2000,
        recoveryAmount: 2312,
        recoveryCoveredDeficit: 2312,
        recoverySourceKey: '2026-09-14',
        recoveryStartKey: '2026-09-21',
        recoveryInstallments: 4,
      );
      app.budgets = [budget];
      app.transactions = [
        _expense(3158, 'Food', DateTime(2026, 9, 7)),
        _expense(3154, 'Food', DateTime(2026, 9, 14)),
      ];

      expect(app.remainingBudget('weekly', DateTime(2026, 9, 14)), -2312);
      expect(
        app.budgetRecovery('weekly', DateTime(2026, 9, 21)),
        closeTo(770.67, 0.01),
      );
      expect(
        app.remainingBudget('weekly', DateTime(2026, 9, 21)),
        closeTo(1229.33, 0.01),
      );
      expect(
        app.budgetRecovery('weekly', DateTime(2026, 9, 28)),
        closeTo(330.29, 0.01),
      );
      expect(
        app.remainingBudget('weekly', DateTime(2026, 9, 28)),
        closeTo(526.86, 0.01),
      );
      expect(
        app.remainingBudget('weekly', DateTime(2026, 10, 1)),
        closeTo(702.48, 0.01),
      );
      expect(
        app.remainingBudget('weekly', DateTime(2026, 10, 5)),
        closeTo(1229.33, 0.01),
      );
      expect(app.remainingBudget('weekly', DateTime(2026, 10, 12)), 2000);
    });

    test('monthly recurring budget deducts previous overage only', () {
      final app = AppProvider();
      final budget = BudgetModel(
        category: 'Food',
        periodType: 'monthly',
        periodKey: '2026-06',
        isRecurring: true,
        limit: 1000,
      );
      app.budgets = [budget];
      app.transactions = [
        _expense(1200, 'Food', DateTime(2026, 6, 12)),
        _expense(500, 'Bills', DateTime(2026, 6, 12)),
        _expense(300, 'Food', DateTime(2026, 7, 3)),
      ];

      expect(app.rolloverOverageForBudget(budget, DateTime(2026, 7, 3)), 200);
      expect(app.remainingBudget('monthly', DateTime(2026, 7, 3)), 500);
    });

    test('unused budget does not carry forward', () {
      final app = AppProvider();
      final budget = BudgetModel(
        category: null,
        periodType: 'weekly',
        periodKey: '2026-06-08',
        isRecurring: true,
        limit: 500,
      );
      app.budgets = [budget];
      app.transactions = [
        _expense(300, 'Food', DateTime(2026, 6, 9)),
        _expense(100, 'Food', DateTime(2026, 6, 16)),
      ];

      expect(app.rolloverOverageForBudget(budget, DateTime(2026, 6, 16)), 0);
      expect(app.remainingBudget('weekly', DateTime(2026, 6, 16)), 400);
    });

    test('excluded expenses do not reduce budget', () {
      final app = AppProvider();
      final budget = BudgetModel(
        category: null,
        periodType: 'weekly',
        periodKey: '2026-06-22',
        isRecurring: true,
        limit: 1000,
      );
      app.transactions = [
        _expense(250, 'Food', DateTime(2026, 6, 23)),
        _expense(700, 'Food', DateTime(2026, 6, 24), excludeFromBudget: true),
      ];

      expect(app.spentForBudget(budget, DateTime(2026, 6, 25)), 250);
    });

    test('weekly budget installments spread an expense across weeks', () {
      final app = AppProvider();
      final weeklyBudget = BudgetModel(
        category: null,
        periodType: 'weekly',
        periodKey: '2026-06-22',
        isRecurring: true,
        limit: 1000,
      );
      final monthlyBudget = BudgetModel(
        category: null,
        periodType: 'monthly',
        periodKey: '2026-06',
        isRecurring: true,
        limit: 2000,
      );
      app.transactions = [
        _expense(
          1000,
          'Occasions',
          DateTime(2026, 6, 23),
          budgetSpreadType: 'weekly',
          budgetInstallments: 4,
        ),
      ];

      expect(app.spentForBudget(weeklyBudget, DateTime(2026, 6, 25)), 250);
      expect(app.spentForBudget(weeklyBudget, DateTime(2026, 6, 30)), 250);
      expect(app.spentForBudget(monthlyBudget, DateTime(2026, 6, 25)), 500);
      expect(app.spentForBudget(monthlyBudget, DateTime(2026, 7, 1)), 500);
    });

    test('weekly forecast exposes future spread commitments', () {
      final app = AppProvider();
      app.budgets = [
        BudgetModel(
          category: null,
          periodType: 'weekly',
          periodKey: '2026-07-08',
          isRecurring: true,
          limit: 1000,
        ),
      ];
      app.transactions = [
        _expense(
          2100,
          'Occasions',
          DateTime(2026, 7, 9),
          budgetSpreadType: 'weekly',
          budgetInstallments: 3,
        ),
      ];

      expect(app.budgetLimit('weekly', DateTime(2026, 7, 16)), 1000);
      expect(app.budgetCommitted('weekly', DateTime(2026, 7, 16)), 700);
      expect(app.remainingBudget('weekly', DateTime(2026, 7, 16)), 300);
      expect(app.budgetCommitted('weekly', DateTime(2026, 7, 23)), 700);
      expect(app.remainingBudget('weekly', DateTime(2026, 7, 23)), 300);
    });

    test('monthly installments preserve the day when possible', () {
      final app = AppProvider();
      final budget = BudgetModel(
        category: null,
        periodType: 'monthly',
        periodKey: '2026-01',
        isRecurring: true,
        limit: 1000,
      );
      app.transactions = [
        _expense(
          900,
          'Occasions',
          DateTime(2026, 1, 31),
          budgetSpreadType: 'monthly',
          budgetInstallments: 3,
        ),
      ];

      expect(app.spentForBudget(budget, DateTime(2026, 1, 31)), 300);
      expect(app.spentForBudget(budget, DateTime(2026, 2, 28)), 300);
      expect(app.spentForBudget(budget, DateTime(2026, 3, 31)), 300);
    });

    test('monthly budget combines month-anchored weekly periods', () {
      final app = AppProvider();
      app.budgets = [
        BudgetModel(
          category: null,
          periodType: 'weekly',
          periodKey: '2026-07-06',
          isRecurring: true,
          limit: 700,
        ),
      ];
      app.transactions = [_expense(700, 'Food', DateTime(2026, 7, 10))];

      expect(app.hasActiveBudget('monthly', DateTime(2026, 7, 10)), isTrue);
      expect(app.remainingBudget('monthly', DateTime(2026, 7, 10)), 2400);
    });

    test('unpaid monthly bill is reserved from its wallet balance', () {
      final app = AppProvider();
      app.wallets = [
        WalletModel(
          id: 1,
          name: 'Cash',
          balance: 5000,
          createdAt: DateTime(2026, 1, 1),
        ),
      ];
      app.bills = [
        BillModel(
          id: 1,
          name: 'Internet',
          amount: 1500,
          dueDay: 20,
          category: 'Bills',
          walletId: 1,
          walletName: 'Cash',
          createdAt: DateTime(2026, 7, 1),
        ),
      ];

      expect(app.availableBalanceForWallet(1, DateTime(2026, 7, 2)), 3500);
      expect(app.isBillReserved(app.bills.first, DateTime(2026, 7, 2)), isTrue);

      app.bills = [app.bills.first.copyWith(lastPaidMonth: '2026-07')];
      expect(app.availableBalanceForWallet(1, DateTime(2026, 7, 20)), 5000);
    });

    test('available balance excludes savings wallets', () {
      final app = AppProvider();
      app.wallets = [
        WalletModel(
          id: 1,
          name: 'Balance',
          balance: 7800,
          createdAt: DateTime(2026, 1, 1),
        ),
        WalletModel(
          id: 2,
          name: 'Savings',
          balance: 100000,
          createdAt: DateTime(2026, 1, 1),
        ),
      ];

      expect(app.totalBalance, 7800);
      expect(app.totalSavings, 100000);
      expect(app.totalFunds, 107800);
    });

    test('home exposes balance before and after reserved bills', () {
      final app = AppProvider();
      app.wallets = [
        WalletModel(
          id: 1,
          name: 'Balance',
          balance: 10000,
          createdAt: DateTime(2026, 1, 1),
        ),
        WalletModel(
          id: 2,
          name: 'Savings',
          balance: 5000,
          createdAt: DateTime(2026, 1, 1),
        ),
      ];
      app.bills = [
        BillModel(
          id: 1,
          name: 'Internet',
          amount: 1500,
          dueDay: 20,
          category: 'Bills',
          walletId: 1,
          walletName: 'Balance',
          createdAt: DateTime(2026, 1, 1),
        ),
      ];

      expect(app.spendableBalanceBeforeBills, 10000);
      expect(app.totalReservedBills, 1500);
      expect(app.totalBalance, 8500);
      expect(app.totalSavings, 5000);
    });

    test('expenses this month reset when the calendar month changes', () {
      final app = AppProvider();
      app.transactions = [
        _expense(1200, 'Bills', DateTime(2026, 7, 31, 23, 59)),
        _expense(350, 'Food', DateTime(2026, 8, 1)),
        _income(2000, DateTime(2026, 8, 1)),
      ];

      expect(app.expensesThisMonth(DateTime(2026, 7, 31)), 1200);
      expect(app.expensesThisMonth(DateTime(2026, 8, 1)), 350);
    });

    test('expenses this month includes transactions excluded from budget', () {
      final app = AppProvider();
      app.transactions = [
        _expense(500, 'Food', DateTime(2026, 8, 1)),
        _expense(
          20000,
          'Others',
          DateTime(2026, 8, 1),
          excludeFromBudget: true,
        ),
        _expense(1200, 'Bills', DateTime(2026, 8, 3), excludeFromBudget: true),
      ];

      expect(app.expensesThisMonth(DateTime(2026, 8, 12)), 21700);
    });

    test('savings transfers are neither income nor expenses', () {
      final app = AppProvider();
      final transfer = TransactionModel(
        amount: 20000,
        type: 'transfer',
        category: 'Savings',
        walletId: 1,
        walletName: 'Bank',
        destinationWalletId: 2,
        destinationWalletName: 'Savings',
        note: 'Monthly savings',
        date: DateTime(2026, 8, 2),
        excludeFromBudget: true,
      );
      app.transactions = [
        _income(50000, DateTime(2026, 8, 1)),
        _expense(5000, 'Food', DateTime(2026, 8, 2)),
        transfer,
      ];

      expect(app.incomeThisMonth(DateTime(2026, 8, 12)), 50000);
      expect(app.expensesThisMonth(DateTime(2026, 8, 12)), 5000);
      expect(transfer.effectOnWallet(1), -20000);
      expect(transfer.effectOnWallet(2), 20000);
      expect(transfer.effectOnWallet(3), 0);
    });

    test(
      'reconciliation adjustment changes balance but not monthly totals',
      () {
        final app = AppProvider();
        final adjustment = TransactionModel(
          amount: 2000,
          type: 'adjustment_out',
          category: 'Others',
          walletId: 1,
          walletName: 'Cash',
          note: 'Balance reconciliation',
          date: DateTime(2026, 8, 16),
          excludeFromBudget: true,
        );
        app.transactions = [adjustment];

        expect(app.incomeThisMonth(DateTime(2026, 8, 16)), 0);
        expect(app.expensesThisMonth(DateTime(2026, 8, 16)), 0);
        expect(adjustment.effectOnWallet(1), -2000);
      },
    );

    test('recurring dates advance weekly and clamp monthly dates', () {
      RecurringRule rule(String frequency, DateTime nextRun) => RecurringRule(
        name: 'Test',
        amount: 100,
        type: 'expense',
        category: 'Others',
        walletId: 1,
        walletName: 'Cash',
        note: '',
        frequency: frequency,
        nextRun: nextRun,
      );

      expect(
        rule('weekly', DateTime(2026, 8, 16)).nextOccurrence(),
        DateTime(2026, 8, 23),
      );
      expect(
        rule('monthly', DateTime(2026, 1, 31)).nextOccurrence(),
        DateTime(2026, 2, 28, 9),
      );
    });

    test('only transaction audit entries can be undone', () {
      final transaction = AuditEntry(
        action: 'created',
        entityType: 'transaction',
        description: 'Expense',
        afterData: const {'id': 1},
        createdAt: DateTime(2026, 8, 16),
      );
      final wallet = AuditEntry(
        action: 'updated',
        entityType: 'wallet',
        description: 'Wallet',
        createdAt: DateTime(2026, 8, 16),
      );

      expect(transaction.canUndo, isTrue);
      expect(wallet.canUndo, isFalse);
    });

    test('a paid bill is reserved again in the next month', () {
      final app = AppProvider();
      app.wallets = [
        WalletModel(
          id: 1,
          name: 'Cash',
          balance: 5000,
          createdAt: DateTime(2026, 1, 1),
        ),
      ];
      app.bills = [
        BillModel(
          id: 1,
          name: 'Internet',
          amount: 1500,
          dueDay: 20,
          category: 'Bills',
          walletId: 1,
          walletName: 'Cash',
          lastPaidMonth: '2026-07',
          createdAt: DateTime(2026, 7, 1),
        ),
      ];

      expect(app.availableBalanceForWallet(1, DateTime(2026, 7, 25)), 5000);
      expect(app.availableBalanceForWallet(1, DateTime(2026, 8, 1)), 3500);
    });

    test('bill notification stays overdue until payment is recorded', () {
      final bill = BillModel(
        id: 1,
        name: 'Internet',
        amount: 1500,
        dueDay: 5,
        category: 'Bills',
        walletId: 1,
        walletName: 'Cash',
        createdAt: DateTime(2026, 1, 1),
      );

      expect(
        NotificationService.instance.nextUnpaidBillDue(
          bill,
          DateTime(2026, 8, 10),
        ),
        DateTime(2026, 8, 5),
      );
      expect(
        NotificationService.instance.nextUnpaidBillDue(
          bill.copyWith(lastPaidMonth: '2026-08'),
          DateTime(2026, 8, 10),
        ),
        DateTime(2026, 9, 5),
      );
    });

    test('legacy budget rows default to monthly', () {
      final budget = BudgetModel.fromMap({
        'id': 1,
        'category': 'Food',
        'month': '2026-06',
        'limit_amount': 500,
      });

      expect(budget.periodType, 'monthly');
      expect(budget.periodKey, '2026-06');
    });
  });
}

TransactionModel _expense(
  double amount,
  String category,
  DateTime date, {
  bool excludeFromBudget = false,
  String? budgetSpreadType,
  int budgetInstallments = 1,
}) => TransactionModel(
  amount: amount,
  type: 'expense',
  category: category,
  walletId: 1,
  walletName: 'Cash',
  note: '',
  date: date,
  excludeFromBudget: excludeFromBudget,
  budgetSpreadType: budgetSpreadType,
  budgetInstallments: budgetInstallments,
);

TransactionModel _income(double amount, DateTime date) => TransactionModel(
  amount: amount,
  type: 'income',
  category: 'Salary',
  walletId: 1,
  walletName: 'Cash',
  note: '',
  date: date,
);
