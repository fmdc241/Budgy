import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/budget_model.dart';
import '../models/goal_model.dart';
import '../models/transaction_model.dart';
import '../models/wallet_model.dart';
import '../services/database_service.dart';
import '../utils/date_formatter.dart';

class AppProvider extends ChangeNotifier {
  final _db = DatabaseService();

  bool loading = true;
  bool darkMode = false;
  List<WalletModel> wallets = [];
  List<TransactionModel> transactions = [];
  List<BudgetModel> budgets = [];
  List<GoalModel> goals = [];

  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    darkMode = prefs.getBool('darkMode') ?? false;
    await refresh();
  }

  Future<void> refresh() async {
    loading = true;
    notifyListeners();
    wallets = await _db.wallets();
    transactions = await _db.transactions();
    budgets = await _db.budgets();
    goals = await _db.goals();
    loading = false;
    notifyListeners();
  }

  Future<void> setDarkMode(bool value) async {
    darkMode = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('darkMode', value);
  }

  double get totalBalance => wallets.fold(0, (sum, wallet) => sum + wallet.balance);
  double get totalSavings => goals.fold(0, (sum, goal) => sum + goal.savedAmount);

  List<TransactionModel> monthTransactions([DateTime? date]) {
    final key = monthKey(date ?? DateTime.now());
    return transactions.where((tx) => monthKey(tx.date) == key).toList();
  }

  double incomeThisMonth([DateTime? date]) => monthTransactions(date)
      .where((tx) => tx.isIncome)
      .fold(0, (sum, tx) => sum + tx.amount);

  double expensesThisMonth([DateTime? date]) => monthTransactions(date)
      .where((tx) => !tx.isIncome)
      .fold(0, (sum, tx) => sum + tx.amount);

  double spentFor(String category, String month) => transactions
      .where((tx) => !tx.isIncome && tx.category == category && monthKey(tx.date) == month)
      .fold(0, (sum, tx) => sum + tx.amount);

  BudgetModel? budgetFor(String category, [DateTime? date]) {
    final key = monthKey(date ?? DateTime.now());
    for (final budget in budgets) {
      if (budget.category == category && budget.month == key) return budget;
    }
    return null;
  }

  double get remainingMonthlyBudget {
    final key = monthKey(DateTime.now());
    final limit = budgets.where((b) => b.month == key).fold(0.0, (sum, b) => sum + b.limit);
    if (limit == 0) return 0;
    return limit - expensesThisMonth();
  }

  Future<void> saveWallet(WalletModel wallet) async {
    await _db.saveWallet(wallet);
    await refresh();
  }

  Future<void> deleteWallet(int id) async {
    await _db.deleteWallet(id);
    await refresh();
  }

  Future<void> saveTransaction(TransactionModel tx) async {
    await _db.saveTransaction(tx);
    await refresh();
  }

  Future<void> deleteTransaction(int id) async {
    await _db.deleteTransaction(id);
    await refresh();
  }

  Future<void> saveBudget(BudgetModel budget) async {
    await _db.saveBudget(budget);
    await refresh();
  }

  Future<void> deleteBudget(int id) async {
    await _db.deleteBudget(id);
    await refresh();
  }

  Future<void> saveGoal(GoalModel goal) async {
    await _db.saveGoal(goal);
    await refresh();
  }

  Future<void> deleteGoal(int id) async {
    await _db.deleteGoal(id);
    await refresh();
  }

  Future<void> resetAll() async {
    await _db.resetAll();
    await refresh();
  }
}
