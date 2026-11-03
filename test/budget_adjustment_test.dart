import 'package:budgy/models/budget_model.dart';
import 'package:budgy/models/transaction_model.dart';
import 'package:budgy/models/wallet_model.dart';
import 'package:budgy/providers/app_provider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  BudgetModel weekly({double daily = 0}) => BudgetModel(
    id: 1,
    periodType: 'weekly',
    periodKey: '2026-09-01',
    isRecurring: true,
    limit: 2000,
    rebalanceStartKey: daily > 0 ? '2026-09-15' : null,
    rebalanceEndMonth: daily > 0 ? '2026-09' : null,
    rebalanceDailyLimit: daily,
  );

  AppProvider appWithBalance(double balance) {
    final app = AppProvider();
    app.wallets = [
      WalletModel(
        id: 1,
        name: 'Cash',
        balance: balance,
        createdAt: DateTime(2026, 1, 1),
      ),
    ];
    app.budgets = [weekly()];
    return app;
  }

  test('future allocation never exceeds normal weekly limit', () {
    final app = appWithBalance(9000);
    expect(
      app.affordableBudgetLimit(
        periodType: 'weekly',
        date: DateTime(2026, 9, 14),
      ),
      2000,
    );
    expect(app.futureBudgetDaysThisMonth(DateTime(2026, 9, 14)), 10);
  });

  test('insufficient balance is divided across only future periods', () {
    final app = appWithBalance(2000);
    expect(
      app.affordableBudgetLimit(
        periodType: 'weekly',
        date: DateTime(2026, 9, 14),
      ),
      1400,
    );
  });

  test('rebalance ignores current deficit and prorates month end', () {
    final app = appWithBalance(2000);
    final budget = weekly(daily: 200);
    app.budgets = [budget];
    app.transactions = [
      TransactionModel(
        amount: 5000,
        type: 'expense',
        category: 'Food',
        walletId: 1,
        walletName: 'Cash',
        note: '',
        date: DateTime(2026, 9, 14),
      ),
    ];

    expect(app.remainingForBudget(budget, DateTime(2026, 9, 14)), -3000);
    expect(app.effectiveRebalanceStart(budget), DateTime(2026, 9, 21));
    expect(app.rolloverOverageForBudget(budget, DateTime(2026, 9, 21)), 0);
    expect(app.remainingForBudget(budget, DateTime(2026, 9, 21)), 1400);
    expect(app.remainingForBudget(budget, DateTime(2026, 9, 28)), 600);
    expect(app.remainingBudget('monthly', DateTime(2026, 9, 14)), 2000);
    expect(app.futureRebalancedMonthlyLimit(DateTime(2026, 9, 14)), 2000);
    expect(
      app.limitForBudgetPeriod(budget, DateTime(2026, 10, 1)),
      closeTo(1142.86, 0.01),
    );
    expect(app.limitForBudgetPeriod(budget, DateTime(2026, 10, 5)), 2000);
  });

  test('monthly affordability never goes below zero', () {
    final app = appWithBalance(500);
    expect(
      app.affordableBudgetLimit(
        periodType: 'monthly',
        safetyBuffer: 1000,
        date: DateTime(2026, 9, 14),
      ),
      0,
    );
  });
}
