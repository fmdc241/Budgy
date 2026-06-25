import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/budget_model.dart';
import '../models/goal_model.dart';
import '../models/transaction_model.dart';
import '../models/wallet_model.dart';
import '../utils/constants.dart';

class DatabaseService {
  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final path = join(await getDatabasesPath(), 'budgy.db');
    _db = await openDatabase(path, version: 1, onCreate: _create);
    return _db!;
  }

  Future<void> _create(Database db, int version) async {
    await db.execute('''
      CREATE TABLE wallets(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        balance REAL NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE transactions(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        amount REAL NOT NULL,
        type TEXT NOT NULL,
        category TEXT NOT NULL,
        wallet_id INTEGER NOT NULL,
        wallet_name TEXT NOT NULL,
        note TEXT,
        date TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE budgets(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        category TEXT NOT NULL,
        month TEXT NOT NULL,
        limit_amount REAL NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE goals(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        target_amount REAL NOT NULL,
        saved_amount REAL NOT NULL,
        deadline TEXT NOT NULL,
        wallet_id INTEGER,
        wallet_name TEXT,
        notes TEXT
      )
    ''');
    final now = DateTime.now().toIso8601String();
    for (final name in defaultWallets) {
      await db.insert('wallets', {'name': name, 'balance': 0.0, 'created_at': now});
    }
  }

  Future<List<WalletModel>> wallets() async {
    final db = await database;
    final rows = await db.query('wallets', orderBy: 'name ASC');
    return rows.map(WalletModel.fromMap).toList();
  }

  Future<int> saveWallet(WalletModel wallet) async {
    final db = await database;
    if (wallet.id == null) return db.insert('wallets', wallet.toMap()..remove('id'));
    return db.update('wallets', wallet.toMap()..remove('id'), where: 'id = ?', whereArgs: [wallet.id]);
  }

  Future<void> deleteWallet(int id) async {
    final db = await database;
    await db.delete('transactions', where: 'wallet_id = ?', whereArgs: [id]);
    await db.delete('wallets', where: 'id = ?', whereArgs: [id]);
    await recalculateWalletBalances();
  }

  Future<List<TransactionModel>> transactions() async {
    final db = await database;
    final rows = await db.query('transactions', orderBy: 'date DESC, id DESC');
    return rows.map(TransactionModel.fromMap).toList();
  }

  Future<int> saveTransaction(TransactionModel tx) async {
    final db = await database;
    final data = tx.toMap()..remove('id');
    final id = tx.id == null
        ? await db.insert('transactions', data)
        : await db.update('transactions', data, where: 'id = ?', whereArgs: [tx.id]);
    await recalculateWalletBalances();
    return id;
  }

  Future<void> deleteTransaction(int id) async {
    final db = await database;
    await db.delete('transactions', where: 'id = ?', whereArgs: [id]);
    await recalculateWalletBalances();
  }

  Future<List<BudgetModel>> budgets() async {
    final db = await database;
    final rows = await db.query('budgets', orderBy: 'month DESC, category ASC');
    return rows.map(BudgetModel.fromMap).toList();
  }

  Future<int> saveBudget(BudgetModel budget) async {
    final db = await database;
    final data = budget.toMap()..remove('id');
    if (budget.id == null) return db.insert('budgets', data);
    return db.update('budgets', data, where: 'id = ?', whereArgs: [budget.id]);
  }

  Future<void> deleteBudget(int id) async {
    final db = await database;
    await db.delete('budgets', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<GoalModel>> goals() async {
    final db = await database;
    final rows = await db.query('goals', orderBy: 'deadline ASC');
    return rows.map(GoalModel.fromMap).toList();
  }

  Future<int> saveGoal(GoalModel goal) async {
    final db = await database;
    final data = goal.toMap()..remove('id');
    if (goal.id == null) return db.insert('goals', data);
    return db.update('goals', data, where: 'id = ?', whereArgs: [goal.id]);
  }

  Future<void> deleteGoal(int id) async {
    final db = await database;
    await db.delete('goals', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> resetAll() async {
    final db = await database;
    await db.delete('transactions');
    await db.delete('budgets');
    await db.delete('goals');
    await db.delete('wallets');
    final now = DateTime.now().toIso8601String();
    for (final name in defaultWallets) {
      await db.insert('wallets', {'name': name, 'balance': 0.0, 'created_at': now});
    }
  }

  Future<void> recalculateWalletBalances() async {
    final db = await database;
    final wallets = await db.query('wallets');
    for (final wallet in wallets) {
      final id = wallet['id'] as int;
      final rows = await db.query('transactions', where: 'wallet_id = ?', whereArgs: [id]);
      double balance = 0;
      for (final row in rows) {
        final amount = (row['amount'] as num).toDouble();
        balance += row['type'] == 'income' ? amount : -amount;
      }
      await db.update('wallets', {'balance': balance}, where: 'id = ?', whereArgs: [id]);
    }
  }
}
