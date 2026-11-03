import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/bill_model.dart';
import '../models/audit_entry.dart';
import '../models/budget_model.dart';
import '../models/goal_model.dart';
import '../models/pay_later_model.dart';
import '../models/recurring_rule.dart';
import '../models/transaction_model.dart';
import '../models/wallet_model.dart';
import '../services/database_service.dart';
import '../services/backup_service.dart';
import '../services/notification_service.dart';
import '../utils/date_formatter.dart';

class AppProvider extends ChangeNotifier {
  final _db = DatabaseService();

  bool loading = true;
  bool darkMode = false;
  bool notificationsEnabled = false;
  bool billAdvanceEnabled = true;
  bool billDueEnabled = true;
  bool billOverdueEnabled = true;
  bool budgetAlertsEnabled = true;
  bool lowBalanceEnabled = true;
  bool savingsReminderEnabled = false;
  int billAdvanceDays = 3;
  int notificationHour = 9;
  int notificationMinute = 0;
  double lowBalanceThreshold = 1000;
  List<WalletModel> wallets = [];
  List<TransactionModel> transactions = [];
  List<BudgetModel> budgets = [];
  List<GoalModel> goals = [];
  List<BillModel> bills = [];
  List<PayLaterModel> payLaterPlans = [];
  List<PayLaterInstallment> payLaterInstallments = [];
  List<RecurringRule> recurringRules = [];
  List<AuditEntry> auditEntries = [];
  Timer? _dateRolloverTimer;

  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    darkMode = prefs.getBool('darkMode') ?? false;
    notificationsEnabled = prefs.getBool('notificationsEnabled') ?? false;
    billAdvanceEnabled = prefs.getBool('billAdvanceEnabled') ?? true;
    billDueEnabled = prefs.getBool('billDueEnabled') ?? true;
    billOverdueEnabled = prefs.getBool('billOverdueEnabled') ?? true;
    budgetAlertsEnabled = prefs.getBool('budgetAlertsEnabled') ?? true;
    lowBalanceEnabled = prefs.getBool('lowBalanceEnabled') ?? true;
    savingsReminderEnabled = prefs.getBool('savingsReminderEnabled') ?? false;
    billAdvanceDays = prefs.getInt('billAdvanceDays') ?? 3;
    notificationHour = prefs.getInt('notificationHour') ?? 9;
    notificationMinute = prefs.getInt('notificationMinute') ?? 0;
    lowBalanceThreshold = prefs.getDouble('lowBalanceThreshold') ?? 1000;
    await NotificationService.instance.initialize();
    await _db.processDueRecurring(DateTime.now());
    await _db.processDuePayLater(DateTime.now());
    await refresh();
    await saveAutomaticBackup();
    await _syncNotifications();
    _scheduleDateRollover();
  }

  Future<void> refresh({bool showLoading = true}) async {
    if (showLoading) {
      loading = true;
      notifyListeners();
    }
    wallets = await _db.wallets();
    transactions = await _db.transactions();
    budgets = await _db.budgets();
    goals = await _db.goals();
    bills = await _db.bills();
    payLaterPlans = await _db.payLaterPlans();
    payLaterInstallments = await _db.payLaterInstallments();
    recurringRules = await _db.recurringRules();
    auditEntries = await _db.auditEntries();
    loading = false;
    notifyListeners();
  }

  Future<void> setDarkMode(bool value) async {
    darkMode = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('darkMode', value);
  }

  Future<bool> setNotificationsEnabled(bool value) async {
    if (value) {
      final granted = await NotificationService.instance.requestPermission();
      if (!granted) return false;
    }
    notificationsEnabled = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notificationsEnabled', value);
    if (value) {
      await _syncNotifications();
    } else {
      await NotificationService.instance.cancelAll();
    }
    return true;
  }

  NotificationSettings get notificationSettings => NotificationSettings(
    enabled: notificationsEnabled,
    billAdvanceEnabled: billAdvanceEnabled,
    billDueEnabled: billDueEnabled,
    billOverdueEnabled: billOverdueEnabled,
    budgetAlertsEnabled: budgetAlertsEnabled,
    lowBalanceEnabled: lowBalanceEnabled,
    savingsReminderEnabled: savingsReminderEnabled,
    advanceDays: billAdvanceDays,
    hour: notificationHour,
    minute: notificationMinute,
    lowBalanceThreshold: lowBalanceThreshold,
  );

  Future<void> updateNotificationPreferences({
    bool? billAdvance,
    bool? billDue,
    bool? billOverdue,
    bool? budgetAlerts,
    bool? lowBalance,
    bool? savingsReminder,
    int? advanceDays,
    int? hour,
    int? minute,
    double? balanceThreshold,
  }) async {
    billAdvanceEnabled = billAdvance ?? billAdvanceEnabled;
    billDueEnabled = billDue ?? billDueEnabled;
    billOverdueEnabled = billOverdue ?? billOverdueEnabled;
    budgetAlertsEnabled = budgetAlerts ?? budgetAlertsEnabled;
    lowBalanceEnabled = lowBalance ?? lowBalanceEnabled;
    savingsReminderEnabled = savingsReminder ?? savingsReminderEnabled;
    billAdvanceDays = advanceDays ?? billAdvanceDays;
    notificationHour = hour ?? notificationHour;
    notificationMinute = minute ?? notificationMinute;
    lowBalanceThreshold = balanceThreshold ?? lowBalanceThreshold;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await Future.wait([
      prefs.setBool('billAdvanceEnabled', billAdvanceEnabled),
      prefs.setBool('billDueEnabled', billDueEnabled),
      prefs.setBool('billOverdueEnabled', billOverdueEnabled),
      prefs.setBool('budgetAlertsEnabled', budgetAlertsEnabled),
      prefs.setBool('lowBalanceEnabled', lowBalanceEnabled),
      prefs.setBool('savingsReminderEnabled', savingsReminderEnabled),
      prefs.setInt('billAdvanceDays', billAdvanceDays),
      prefs.setInt('notificationHour', notificationHour),
      prefs.setInt('notificationMinute', notificationMinute),
      prefs.setDouble('lowBalanceThreshold', lowBalanceThreshold),
    ]);
    await _syncNotifications();
  }

  Future<void> sendTestNotification() =>
      NotificationService.instance.showTestNotification();

  Future<void> _syncNotifications() async {
    await NotificationService.instance.syncScheduled(
      bills: bills,
      payLaterPlans: payLaterPlans,
      payLaterInstallments: payLaterInstallments,
      goals: goals,
      settings: notificationSettings,
    );
    if (notificationsEnabled) await _evaluateInstantAlerts();
  }

  Future<void> _evaluateInstantAlerts() async {
    final prefs = await SharedPreferences.getInstance();
    if (budgetAlertsEnabled) {
      for (final budget in budgets.where(isBudgetActive)) {
        final limit = effectiveBudgetLimit(budget);
        if (limit <= 0) continue;
        final spent = spentForBudget(budget);
        final ratio = spent / limit;
        final period = budgetPeriodKey(budget.periodType, DateTime.now());
        final prefix = 'budgetAlert.${budget.id ?? budget.hashCode}.$period';
        final sent80 = prefs.getBool('$prefix.80') ?? false;
        final sent100 = prefs.getBool('$prefix.100') ?? false;
        if (ratio >= 1 && !sent100) {
          await NotificationService.instance.showBudgetAlert(
            id: (budget.id ?? 0) * 10 + 1,
            title: '${budget.category ?? 'Overall'} budget reached',
            body: 'You have used 100% of this ${budget.periodType} budget.',
          );
          await prefs.setBool('$prefix.100', true);
          await prefs.setBool('$prefix.80', true);
        } else if (ratio >= .8 && !sent80) {
          await NotificationService.instance.showBudgetAlert(
            id: (budget.id ?? 0) * 10,
            title: '${budget.category ?? 'Overall'} budget is at 80%',
            body:
                'You have ${((1 - ratio) * 100).clamp(0, 100).round()}% remaining.',
          );
          await prefs.setBool('$prefix.80', true);
        } else if (ratio < .8) {
          await prefs.remove('$prefix.80');
          await prefs.remove('$prefix.100');
        } else if (ratio < 1) {
          await prefs.remove('$prefix.100');
        }
      }
    }
    for (final wallet in wallets) {
      final key = 'lowBalanceAlert.${wallet.id}';
      final balance = availableBalanceForWallet(wallet.id!);
      final active = prefs.getBool(key) ?? false;
      final hasActivity =
          wallet.baseBalance != 0 ||
          transactions.any((tx) => tx.walletId == wallet.id) ||
          bills.any((bill) => bill.walletId == wallet.id) ||
          payLaterPlans.any((plan) => plan.walletId == wallet.id);
      if (lowBalanceEnabled &&
          hasActivity &&
          balance <= lowBalanceThreshold &&
          !active) {
        await NotificationService.instance.showLowBalanceAlert(
          walletId: wallet.id!,
          walletName: wallet.name,
          balance: balance,
        );
        await prefs.setBool(key, true);
      } else if (!lowBalanceEnabled || balance > lowBalanceThreshold) {
        await prefs.setBool(key, false);
      }
    }
  }

  void _scheduleDateRollover() {
    _dateRolloverTimer?.cancel();
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    _dateRolloverTimer = Timer(tomorrow.difference(now), () async {
      await _db.processDueRecurring(DateTime.now());
      await _db.processDuePayLater(DateTime.now());
      await refresh();
      await _syncNotifications();
      _scheduleDateRollover();
    });
  }

  bool isSavingsWallet(WalletModel wallet) =>
      wallet.name.toLowerCase().contains('saving');

  double get spendableBalanceBeforeBills => wallets
      .where((wallet) => !isSavingsWallet(wallet))
      .fold(0, (sum, wallet) => sum + wallet.balance);

  double get totalReservedBills => wallets
      .where((wallet) => !isSavingsWallet(wallet))
      .fold(0, (sum, wallet) => sum + reservedBillsForWallet(wallet.id!));

  double get totalReservedPayLater => wallets
      .where((wallet) => !isSavingsWallet(wallet))
      .fold(0, (sum, wallet) => sum + reservedPayLaterForWallet(wallet.id!));

  double get totalReservedPayments =>
      totalReservedBills + totalReservedPayLater;

  double get totalBalance =>
      spendableBalanceBeforeBills - totalReservedPayments;

  double get totalFunds =>
      wallets.fold<double>(0, (sum, wallet) => sum + wallet.balance);

  double get totalSavings {
    final savingsWalletIds = wallets
        .where(isSavingsWallet)
        .map((wallet) => wallet.id)
        .whereType<int>()
        .toSet();
    final walletSavings = wallets
        .where((wallet) => savingsWalletIds.contains(wallet.id))
        .fold(0.0, (sum, wallet) => sum + wallet.balance);
    final unlinkedGoalSavings = goals
        .where((goal) => !savingsWalletIds.contains(goal.walletId))
        .fold(0.0, (sum, goal) => sum + goal.savedAmount);
    return walletSavings + unlinkedGoalSavings;
  }

  bool isBillReserved(BillModel bill, [DateTime? date]) {
    final target = date ?? DateTime.now();
    return bill.isActive &&
        bill.walletId != null &&
        !bill.createdAt.isAfter(target) &&
        bill.lastPaidMonth != monthKey(target);
  }

  double reservedBillsForWallet(int walletId, [DateTime? date]) => bills
      .where((bill) => bill.walletId == walletId && isBillReserved(bill, date))
      .fold(0, (sum, bill) => sum + bill.amount);

  double reservedPayLaterForWallet(int walletId, [DateTime? date]) {
    final target = date ?? DateTime.now();
    final key = monthKey(target);
    final planIds = payLaterPlans
        .where((plan) => plan.isActive && plan.walletId == walletId)
        .map((plan) => plan.id)
        .whereType<int>()
        .toSet();
    return payLaterInstallments
        .where(
          (item) =>
              planIds.contains(item.planId) &&
              !item.isPaid &&
              monthKey(item.dueDate) == key,
        )
        .fold(0, (sum, item) => sum + item.amount);
  }

  List<PayLaterInstallment> installmentsForPlan(int planId) =>
      payLaterInstallments.where((item) => item.planId == planId).toList();

  double outstandingForPayLater(int planId) => installmentsForPlan(
    planId,
  ).where((item) => !item.isPaid).fold(0, (sum, item) => sum + item.amount);

  double get totalPayLaterOutstanding => payLaterPlans
      .where((plan) => plan.id != null)
      .fold(0, (sum, plan) => sum + outstandingForPayLater(plan.id!));

  double availableBalanceForWallet(int walletId, [DateTime? date]) {
    final wallet = wallets.where((item) => item.id == walletId).firstOrNull;
    if (wallet == null) return 0;
    return wallet.balance -
        reservedBillsForWallet(walletId, date) -
        reservedPayLaterForWallet(walletId, date);
  }

  List<TransactionModel> monthTransactions([DateTime? date]) {
    final key = monthKey(date ?? DateTime.now());
    return transactions.where((tx) => monthKey(tx.date) == key).toList();
  }

  double incomeThisMonth([DateTime? date]) => monthTransactions(
    date,
  ).where((tx) => tx.isIncome).fold(0, (sum, tx) => sum + tx.amount);

  double expensesThisMonth([DateTime? date]) => monthTransactions(
    date,
  ).where((tx) => tx.isExpense).fold(0, (sum, tx) => sum + tx.amount);

  bool isBudgetActive(BudgetModel budget, [DateTime? date]) =>
      budget.isRecurring ||
      budget.periodKey ==
          budgetPeriodKey(budget.periodType, date ?? DateTime.now());

  double spentForBudget(BudgetModel budget, [DateTime? date]) {
    final targetKey = budget.isRecurring
        ? budgetPeriodKey(budget.periodType, date ?? DateTime.now())
        : budget.periodKey;
    return spentForBudgetPeriod(budget, targetKey);
  }

  double spentForBudgetPeriod(BudgetModel budget, String periodKey) {
    return transactions
        .where(
          (tx) =>
              tx.isExpense &&
              !tx.excludeFromBudget &&
              (budget.category == null || tx.category == budget.category),
        )
        .fold(
          0,
          (sum, tx) =>
              sum +
              _transactionAmountForPeriod(tx, budget.periodType, periodKey),
        );
  }

  double _transactionAmountForPeriod(
    TransactionModel tx,
    String budgetPeriodType,
    String periodKey,
  ) {
    if (!tx.isBudgetSpread) {
      return budgetPeriodKey(budgetPeriodType, tx.date) == periodKey
          ? tx.amount
          : 0;
    }

    final installmentAmount = tx.amount / tx.budgetInstallments;
    double amount = 0;
    for (var index = 0; index < tx.budgetInstallments; index++) {
      final installmentDate = addBudgetPeriods(
        tx.date,
        tx.budgetSpreadType!,
        index,
      );
      if (budgetPeriodKey(budgetPeriodType, installmentDate) == periodKey) {
        amount += installmentAmount;
      }
    }
    return amount;
  }

  double rolloverOverageForBudget(BudgetModel budget, [DateTime? date]) {
    if (!budget.isRecurring) return 0;
    final target = date ?? DateTime.now();
    final targetPeriod = budget.periodType == 'weekly'
        ? startOfWeek(target)
        : DateTime(target.year, target.month);
    final savedPeriod = budgetPeriodDateFromKey(
      budget.periodType,
      budget.periodKey,
    );
    var cursor = budget.periodType == 'weekly'
        ? startOfWeek(savedPeriod)
        : savedPeriod;
    if (budget.hasRebalancePlan && budget.isWeekly) {
      final rebalanceStart = effectiveRebalanceStart(budget)!;
      if (!targetPeriod.isBefore(rebalanceStart)) {
        cursor = rebalanceStart;
      }
    }
    if (!cursor.isBefore(targetPeriod)) return 0;

    var overage = 0.0;
    while (cursor.isBefore(targetPeriod)) {
      final spent = spentForBudgetPeriod(
        budget,
        budgetPeriodKey(budget.periodType, cursor),
      );
      final recovery = recoveryForBudget(budget, cursor);
      final periodLimit = limitForBudgetPeriod(budget, cursor);
      overage = (overage + recovery + spent - periodLimit)
          .clamp(0, double.infinity)
          .toDouble();
      if (budget.recoverySourceKey ==
          budgetPeriodKey(budget.periodType, cursor)) {
        overage = (overage - budget.recoveryCoveredDeficit)
            .clamp(0, double.infinity)
            .toDouble();
      }
      cursor = addBudgetPeriods(cursor, budget.periodType, 1);
    }
    return overage;
  }

  double limitForBudgetPeriod(BudgetModel budget, [DateTime? date]) {
    if (!budget.isWeekly) return budget.limit;
    final target = date ?? DateTime.now();
    if (budget.hasRebalancePlan) {
      final period = startOfWeek(target);
      final start = effectiveRebalanceStart(budget)!;
      if (!period.isBefore(start) &&
          monthKey(period) == budget.rebalanceEndMonth) {
        return budget.rebalanceDailyLimit * budgetPeriodDays(period);
      }
    }
    return budget.limit * budgetPeriodDays(target) / 7;
  }

  DateTime? effectiveRebalanceStart(BudgetModel budget) {
    if (!budget.hasRebalancePlan || !budget.isWeekly) return null;
    final stored = budgetPeriodDateFromKey('weekly', budget.rebalanceStartKey!);
    final normalized = startOfWeek(stored);
    return stored == normalized
        ? stored
        : addBudgetPeriods(normalized, 'weekly', 1);
  }

  double effectiveBudgetLimit(BudgetModel budget, [DateTime? date]) =>
      limitForBudgetPeriod(budget, date) -
      rolloverOverageForBudget(budget, date) -
      recoveryForBudget(budget, date);

  double remainingForBudget(BudgetModel budget, [DateTime? date]) =>
      effectiveBudgetLimit(budget, date) - spentForBudget(budget, date);

  double recoveryForBudget(BudgetModel budget, [DateTime? date]) {
    if (!budget.hasRecoveryPlan) return 0;
    final targetKey = budgetPeriodKey(
      budget.periodType,
      date ?? DateTime.now(),
    );
    var cursor = budgetPeriodDateFromKey(
      budget.periodType,
      budget.recoveryStartKey!,
    );
    final periods = <DateTime>[];
    for (var index = 0; index < budget.recoveryInstallments; index++) {
      periods.add(cursor);
      cursor = addBudgetPeriods(cursor, budget.periodType, 1);
    }
    final totalWeight = periods.fold<double>(
      0,
      (sum, period) => sum + (budget.isWeekly ? budgetPeriodDays(period) : 1),
    );
    for (final period in periods) {
      if (budgetPeriodKey(budget.periodType, period) == targetKey) {
        final weight = budget.isWeekly ? budgetPeriodDays(period) : 1;
        return budget.recoveryAmount * weight / totalWeight;
      }
    }
    return 0;
  }

  double _futureRecoveryAfter(BudgetModel budget, DateTime date) {
    if (!budget.hasRecoveryPlan) return 0;
    final currentStart = startOfWeek(date);
    var cursor = budgetPeriodDateFromKey('weekly', budget.recoveryStartKey!);
    var total = 0.0;
    for (var index = 0; index < budget.recoveryInstallments; index++) {
      if (cursor.isAfter(currentStart)) {
        total += recoveryForBudget(budget, cursor);
      }
      cursor = addBudgetPeriods(cursor, 'weekly', 1);
    }
    return total;
  }

  BudgetModel? budgetFor(String category) {
    BudgetModel? find(String periodType, String? budgetCategory) {
      for (final budget in budgets) {
        if (isBudgetActive(budget) &&
            budget.periodType == periodType &&
            budget.category == budgetCategory) {
          return budget;
        }
      }
      return null;
    }

    return find('weekly', category) ??
        find('monthly', category) ??
        find('weekly', null) ??
        find('monthly', null);
  }

  bool hasActiveBudget(String periodType, [DateTime? date]) {
    final hasRequested = budgets.any(
      (budget) =>
          budget.periodType == periodType && isBudgetActive(budget, date),
    );
    if (periodType != 'monthly') return hasRequested;
    return hasRequested ||
        budgets.any(
          (budget) =>
              budget.periodType == 'weekly' && isBudgetActive(budget, date),
        );
  }

  double remainingBudget(String periodType, [DateTime? date]) {
    if (periodType == 'monthly' && hasActiveBudget('weekly', date)) {
      return _monthlyBudgetFromWeekly(date ?? DateTime.now());
    }
    final active = budgets
        .where(
          (budget) =>
              budget.periodType == periodType && isBudgetActive(budget, date),
        )
        .toList();
    if (active.isEmpty) return 0;

    for (final budget in active) {
      if (budget.isOverall) {
        return remainingForBudget(budget, date);
      }
    }

    return active.fold<double>(
      0,
      (sum, budget) => sum + remainingForBudget(budget, date),
    );
  }

  double budgetLimit(String periodType, [DateTime? date]) {
    final active = budgets
        .where(
          (budget) =>
              budget.periodType == periodType && isBudgetActive(budget, date),
        )
        .toList();
    if (active.isEmpty) return 0;

    final overall = active.where((budget) => budget.isOverall).firstOrNull;
    if (overall != null) return limitForBudgetPeriod(overall, date);
    return active.fold<double>(
      0,
      (sum, budget) => sum + limitForBudgetPeriod(budget, date),
    );
  }

  double budgetCommitted(String periodType, [DateTime? date]) {
    final target = date ?? DateTime.now();
    final active = budgets
        .where(
          (budget) =>
              budget.periodType == periodType && isBudgetActive(budget, target),
        )
        .toList();
    if (active.isEmpty) return 0;

    final overall = active.where((budget) => budget.isOverall).firstOrNull;
    if (overall != null) return spentForBudget(overall, target);
    return active.fold<double>(
      0,
      (sum, budget) => sum + spentForBudget(budget, target),
    );
  }

  double budgetRollover(String periodType, [DateTime? date]) {
    final target = date ?? DateTime.now();
    final active = budgets
        .where(
          (budget) =>
              budget.periodType == periodType && isBudgetActive(budget, target),
        )
        .toList();
    if (active.isEmpty) return 0;

    final overall = active.where((budget) => budget.isOverall).firstOrNull;
    if (overall != null) return rolloverOverageForBudget(overall, target);
    return active.fold<double>(
      0,
      (sum, budget) => sum + rolloverOverageForBudget(budget, target),
    );
  }

  double budgetRecovery(String periodType, [DateTime? date]) {
    final target = date ?? DateTime.now();
    final active = budgets
        .where(
          (budget) =>
              budget.periodType == periodType && isBudgetActive(budget, target),
        )
        .toList();
    if (active.isEmpty) return 0;

    final overall = active.where((budget) => budget.isOverall).firstOrNull;
    if (overall != null) return recoveryForBudget(overall, target);
    return active.fold<double>(
      0,
      (sum, budget) => sum + recoveryForBudget(budget, target),
    );
  }

  double _monthlyBudgetFromWeekly(DateTime date) {
    final weekly = budgets
        .where(
          (budget) =>
              budget.periodType == 'weekly' && isBudgetActive(budget, date),
        )
        .toList();
    if (weekly.isEmpty) return 0;

    final overall = weekly.where((budget) => budget.isOverall).firstOrNull;
    final sources = overall == null ? weekly : [overall];
    final periods = <DateTime>[];
    var periodCursor = DateTime(date.year, date.month, 1);
    while (periodCursor.month == date.month && periodCursor.year == date.year) {
      periods.add(periodCursor);
      periodCursor = addBudgetPeriods(periodCursor, 'weekly', 1);
    }

    return sources.fold<double>(0, (sum, weeklyBudget) {
      if (weeklyBudget.hasRebalancePlan &&
          weeklyBudget.rebalanceEndMonth == monthKey(date)) {
        final rebalanceStart = effectiveRebalanceStart(weeklyBudget)!;
        var futureRemaining = 0.0;
        var cursor = rebalanceStart;
        while (cursor.month == date.month && cursor.year == date.year) {
          final key = budgetPeriodKey('weekly', cursor);
          futureRemaining +=
              limitForBudgetPeriod(weeklyBudget, cursor) -
              spentForBudgetPeriod(weeklyBudget, key) -
              recoveryForBudget(weeklyBudget, cursor);
          cursor = addBudgetPeriods(cursor, 'weekly', 1);
        }
        return sum + futureRemaining;
      }
      var monthlyLimit = 0.0;
      for (final period in periods) {
        monthlyLimit += limitForBudgetPeriod(weeklyBudget, period);
      }
      final monthlyBudget = BudgetModel(
        category: weeklyBudget.category,
        periodType: 'monthly',
        periodKey: monthKey(date),
        isRecurring: true,
        limit: monthlyLimit,
      );
      var recovery = 0.0;
      for (final period in periods) {
        recovery += recoveryForBudget(weeklyBudget, period);
      }
      final openingOverage = rolloverOverageForBudget(
        weeklyBudget,
        DateTime(date.year, date.month),
      );
      return sum +
          monthlyLimit -
          spentForBudget(monthlyBudget, date) -
          recovery -
          openingOverage;
    });
  }

  double get remainingWeeklyBudget => remainingBudget('weekly');
  double get remainingMonthlyBudget => remainingBudget('monthly');

  double futureRebalancedMonthlyLimit([DateTime? date]) {
    final target = date ?? DateTime.now();
    final weekly = overallWeeklyBudget(target);
    if (weekly == null ||
        !weekly.hasRebalancePlan ||
        weekly.rebalanceEndMonth != monthKey(target)) {
      return 0;
    }
    var total = 0.0;
    var cursor = effectiveRebalanceStart(weekly)!;
    while (cursor.month == target.month && cursor.year == target.year) {
      total += limitForBudgetPeriod(weekly, cursor);
      cursor = addBudgetPeriods(cursor, 'weekly', 1);
    }
    return total;
  }

  int remainingDaysInMonth([DateTime? date]) {
    final target = date ?? DateTime.now();
    final lastDay = DateTime(target.year, target.month + 1, 0).day;
    return lastDay - target.day + 1;
  }

  DateTime nextBudgetPeriod([DateTime? date]) =>
      addBudgetPeriods(startOfWeek(date ?? DateTime.now()), 'weekly', 1);

  int futureBudgetDaysThisMonth([DateTime? date]) {
    final target = date ?? DateTime.now();
    final start = nextBudgetPeriod(target);
    if (start.month != target.month || start.year != target.year) return 0;
    return DateTime(target.year, target.month + 1, 0).day - start.day + 1;
  }

  BudgetModel? overallWeeklyBudget([DateTime? date]) => budgets
      .where(
        (budget) =>
            budget.periodType == 'weekly' &&
            budget.isOverall &&
            isBudgetActive(budget, date),
      )
      .firstOrNull;

  double affordableBudgetLimit({
    required String periodType,
    double safetyBuffer = 0,
    DateTime? date,
  }) {
    final target = date ?? DateTime.now();
    final usable = (totalBalance - safetyBuffer)
        .clamp(0, double.infinity)
        .toDouble();
    if (periodType == 'monthly') return usable;
    final weekly = overallWeeklyBudget(target);
    final futureDays = futureBudgetDaysThisMonth(target);
    if (weekly == null || futureDays == 0) return 0;
    final affordableDaily = usable / futureDays;
    final normalDaily = weekly.limit / 7;
    return math.min(affordableDaily, normalDaily) * 7;
  }

  Future<double> adjustBudgetToAvailableBalance({
    required String periodType,
    double safetyBuffer = 0,
    DateTime? date,
  }) async {
    final target = date ?? DateTime.now();
    if (periodType != 'weekly') {
      throw StateError(
        'Available-balance adjustment requires a weekly budget.',
      );
    }
    final existing = overallWeeklyBudget(target);
    if (existing == null) {
      throw StateError('Add an overall weekly budget first.');
    }
    final futureDays = futureBudgetDaysThisMonth(target);
    if (futureDays == 0) {
      throw StateError('There are no future budget periods left this month.');
    }
    final fullWeekLimit = affordableBudgetLimit(
      periodType: 'weekly',
      safetyBuffer: safetyBuffer,
      date: target,
    );
    await _db.saveBudget(
      existing.copyWith(
        clearRecovery: true,
        rebalanceStartKey: budgetPeriodKey('weekly', nextBudgetPeriod(target)),
        rebalanceEndMonth: monthKey(target),
        rebalanceDailyLimit: fullWeekLimit / 7,
      ),
    );
    await refresh(showLoading: false);
    await _syncNotifications();
    return fullWeekLimit;
  }

  Future<int> saveWallet(WalletModel wallet) async {
    final id = await _db.saveWallet(wallet);
    await refresh();
    await _syncNotifications();
    return id;
  }

  Future<void> saveWalletWithBalance(
    WalletModel wallet,
    double targetBalance,
  ) async {
    final id = await _db.saveWallet(wallet);
    await _db.setWalletBalance(id, targetBalance);
    await refresh();
    await _syncNotifications();
  }

  Future<void> deleteWallet(int id) async {
    await _db.deleteWallet(id);
    await refresh();
    await _syncNotifications();
  }

  Future<void> saveTransaction(TransactionModel tx) async {
    await _db.saveTransaction(tx);
    await refresh();
    await _syncNotifications();
  }

  Future<double> reconcileWallet(
    WalletModel wallet,
    double actualBalance,
  ) async {
    final current = wallets.firstWhere((item) => item.id == wallet.id).balance;
    final difference = actualBalance - current;
    if (difference.abs() < .005) return 0;
    await saveAutomaticBackup();
    await saveTransaction(
      TransactionModel(
        amount: difference.abs(),
        type: difference > 0 ? 'adjustment_in' : 'adjustment_out',
        category: 'Others',
        walletId: wallet.id!,
        walletName: wallet.name,
        note: 'Balance reconciliation',
        date: DateTime.now(),
        excludeFromBudget: true,
      ),
    );
    return difference;
  }

  Future<bool> undoAudit(AuditEntry entry) async {
    if (entry.id == null) return false;
    final changed = await _db.undoAudit(entry.id!);
    if (changed) {
      await refresh();
      await _syncNotifications();
    }
    return changed;
  }

  Future<void> saveRecurringRule(RecurringRule rule) async {
    await _db.saveRecurringRule(rule);
    await _db.processDueRecurring(DateTime.now());
    await refresh();
    await _syncNotifications();
  }

  Future<void> deleteRecurringRule(int id) async {
    await _db.deleteRecurringRule(id);
    await refresh();
  }

  Future<bool> exportBackup() async =>
      BackupService().exportJson(await _db.exportData());

  Future<bool> exportTransactionsCsv() async =>
      BackupService().exportCsv(transactions);

  Future<bool> restoreBackup() async {
    final data = await BackupService().importJson();
    if (data == null) return false;
    await saveAutomaticBackup();
    await _db.importData(data);
    await refresh();
    await _syncNotifications();
    return true;
  }

  Future<void> saveAutomaticBackup() async {
    try {
      await BackupService().saveAutomaticBackup(await _db.exportData());
    } catch (_) {
      // The database remains usable if platform backup storage is unavailable.
    }
  }

  Future<void> deleteTransaction(int id) async {
    await _db.deleteTransaction(id);
    await refresh();
    await _syncNotifications();
  }

  Future<void> saveBudget(BudgetModel budget) async {
    await _db.saveBudget(budget);
    await refresh();
    await _syncNotifications();
  }

  Future<double> spreadWeeklyDeficit({
    int installments = 4,
    DateTime? date,
  }) async {
    if (installments < 2) return 0;
    final target = date ?? DateTime.now();
    final active = budgets
        .where(
          (budget) =>
              budget.periodType == 'weekly' && isBudgetActive(budget, target),
        )
        .toList();
    final overall = active.where((budget) => budget.isOverall).firstOrNull;
    final sources = overall == null ? active : [overall];
    var coveredDeficit = 0.0;

    for (final budget in sources) {
      final remaining = remainingForBudget(budget, target);
      if (remaining >= 0) continue;
      final deficit = -remaining;
      final outstanding = _futureRecoveryAfter(budget, target);
      final nextPeriod = addBudgetPeriods(startOfWeek(target), 'weekly', 1);
      await _db.saveBudget(
        budget.copyWith(
          recoveryAmount: deficit + outstanding,
          recoveryCoveredDeficit: deficit,
          recoverySourceKey: budgetPeriodKey('weekly', target),
          recoveryStartKey: budgetPeriodKey('weekly', nextPeriod),
          recoveryInstallments: installments,
        ),
      );
      coveredDeficit += deficit;
    }

    if (coveredDeficit > 0) {
      await refresh();
      await _syncNotifications();
    }
    return coveredDeficit;
  }

  Future<void> deleteBudget(int id) async {
    await _db.deleteBudget(id);
    await refresh();
    await _syncNotifications();
  }

  Future<void> saveGoal(GoalModel goal) async {
    await _db.saveGoal(goal);
    await refresh();
    await _syncNotifications();
  }

  Future<void> addSavingsToGoal(GoalModel goal, double amount) async {
    if (amount <= 0) return;
    await _db.saveGoal(goal.copyWith(savedAmount: goal.savedAmount + amount));
    await refresh();
    await _syncNotifications();
  }

  Future<void> deleteGoal(int id) async {
    await _db.deleteGoal(id);
    await refresh();
    await _syncNotifications();
  }

  Future<void> saveBill(BillModel bill) async {
    await _db.saveBill(bill);
    await refresh();
    await _syncNotifications();
  }

  Future<bool> payBill(int id) async {
    final paid = await _db.payBill(id, DateTime.now());
    await refresh();
    await _syncNotifications();
    return paid;
  }

  Future<void> deleteBill(int id) async {
    await _db.deleteBill(id);
    await NotificationService.instance.cancelBill(id);
    await refresh();
    await _syncNotifications();
  }

  Future<void> savePayLater(PayLaterModel plan) async {
    await _db.savePayLater(plan);
    await _db.processDuePayLater(DateTime.now());
    await refresh();
    await _syncNotifications();
  }

  Future<void> deletePayLater(int id) async {
    await _db.deletePayLater(id);
    await refresh();
    await _syncNotifications();
  }

  Future<void> setPayLaterActive(int id, bool active) async {
    await _db.setPayLaterActive(id, active);
    await refresh();
    await _syncNotifications();
  }

  Future<bool> payNextPayLaterInstallment(int planId) async {
    final paid = await _db.payNextPayLaterInstallment(planId, DateTime.now());
    await refresh();
    await _syncNotifications();
    return paid;
  }

  Future<void> resetAll() async {
    await saveAutomaticBackup();
    await _db.resetAll();
    await NotificationService.instance.cancelAll();
    await refresh();
  }

  @override
  void dispose() {
    _dateRolloverTimer?.cancel();
    super.dispose();
  }
}
