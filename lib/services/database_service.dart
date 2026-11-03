import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/bill_model.dart';
import '../models/audit_entry.dart';
import '../models/budget_model.dart';
import '../models/goal_model.dart';
import '../models/pay_later_model.dart';
import '../models/recurring_rule.dart';
import '../models/transaction_model.dart';
import '../models/wallet_model.dart';
import '../utils/constants.dart';

class DatabaseService {
  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final path = join(await getDatabasesPath(), 'budgy.db');
    _db = await openDatabase(
      path,
      version: 15,
      onCreate: _create,
      onUpgrade: _upgrade,
    );
    return _db!;
  }

  Future<void> _create(Database db, int version) async {
    await db.execute('''
      CREATE TABLE wallets(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        base_balance REAL NOT NULL DEFAULT 0,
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
        date TEXT NOT NULL,
        exclude_from_budget INTEGER NOT NULL DEFAULT 0,
        budget_spread_type TEXT,
        budget_installments INTEGER NOT NULL DEFAULT 1,
        bill_id INTEGER,
        pay_later_installment_id INTEGER,
        destination_wallet_id INTEGER,
        destination_wallet_name TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE budgets(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        category TEXT NOT NULL,
        month TEXT NOT NULL,
        period_type TEXT NOT NULL DEFAULT 'monthly',
        is_recurring INTEGER NOT NULL DEFAULT 0,
        limit_amount REAL NOT NULL,
        recovery_amount REAL NOT NULL DEFAULT 0,
        recovery_covered_deficit REAL NOT NULL DEFAULT 0,
        recovery_source_key TEXT,
        recovery_start_key TEXT,
        recovery_installments INTEGER NOT NULL DEFAULT 0,
        rebalance_start_key TEXT,
        rebalance_end_month TEXT,
        rebalance_daily_limit REAL NOT NULL DEFAULT 0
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
    await _createBillsTable(db);
    await _createPayLaterTables(db);
    await _createSupportTables(db);
    final now = DateTime.now().toIso8601String();
    for (final name in defaultWallets) {
      await db.insert('wallets', {
        'name': name,
        'base_balance': 0.0,
        'balance': 0.0,
        'created_at': now,
      });
    }
  }

  Future<void> _upgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute(
        "ALTER TABLE budgets ADD COLUMN period_type TEXT NOT NULL DEFAULT 'monthly'",
      );
    }
    if (oldVersion < 4) {
      await db.execute(
        'ALTER TABLE budgets ADD COLUMN is_recurring INTEGER NOT NULL DEFAULT 0',
      );
      await db.execute('DROP INDEX IF EXISTS budget_period_category');
    }
    if (oldVersion < 5) {
      await db.execute(
        'ALTER TABLE wallets ADD COLUMN base_balance REAL NOT NULL DEFAULT 0',
      );
      await _createBillsTable(db);
      await _recalculateWalletBalances(db);
    }
    if (oldVersion < 6) {
      await db.execute(
        'ALTER TABLE transactions ADD COLUMN exclude_from_budget INTEGER NOT NULL DEFAULT 0',
      );
    }
    if (oldVersion < 7) {
      await db.execute(
        'ALTER TABLE transactions ADD COLUMN budget_spread_type TEXT',
      );
      await db.execute(
        'ALTER TABLE transactions ADD COLUMN budget_installments INTEGER NOT NULL DEFAULT 1',
      );
    }
    if (oldVersion < 8) {
      await db.execute('ALTER TABLE bills ADD COLUMN last_paid_month TEXT');
    }
    if (oldVersion < 9) {
      await db.execute('ALTER TABLE transactions ADD COLUMN bill_id INTEGER');
      await db.execute('''
        UPDATE transactions
        SET exclude_from_budget = 1,
            bill_id = (
              SELECT bills.id
              FROM bills
              WHERE bills.name = transactions.note
                AND bills.amount = transactions.amount
                AND bills.wallet_id = transactions.wallet_id
                AND bills.category = transactions.category
                AND bills.last_paid_month = substr(transactions.date, 1, 7)
              LIMIT 1
            )
        WHERE type = 'expense'
          AND EXISTS (
            SELECT 1
            FROM bills
            WHERE bills.name = transactions.note
              AND bills.amount = transactions.amount
              AND bills.wallet_id = transactions.wallet_id
              AND bills.category = transactions.category
              AND bills.last_paid_month = substr(transactions.date, 1, 7)
          )
      ''');
    }
    if (oldVersion < 10) {
      await db.execute(
        'ALTER TABLE transactions ADD COLUMN destination_wallet_id INTEGER',
      );
      await db.execute(
        'ALTER TABLE transactions ADD COLUMN destination_wallet_name TEXT',
      );
    }
    if (oldVersion < 11) {
      await _createSupportTables(db);
    }
    if (oldVersion < 12) {
      await _attachLegacyBillsToPrimaryWallet(db);
    }
    if (oldVersion < 13) {
      await db.execute(
        'ALTER TABLE budgets ADD COLUMN recovery_amount REAL NOT NULL DEFAULT 0',
      );
      await db.execute(
        'ALTER TABLE budgets ADD COLUMN recovery_covered_deficit REAL NOT NULL DEFAULT 0',
      );
      await db.execute(
        'ALTER TABLE budgets ADD COLUMN recovery_source_key TEXT',
      );
      await db.execute(
        'ALTER TABLE budgets ADD COLUMN recovery_start_key TEXT',
      );
      await db.execute(
        'ALTER TABLE budgets ADD COLUMN recovery_installments INTEGER NOT NULL DEFAULT 0',
      );
    }
    if (oldVersion < 14) {
      await _createPayLaterTables(db);
      await db.execute(
        'ALTER TABLE transactions ADD COLUMN pay_later_installment_id INTEGER',
      );
    }
    if (oldVersion < 15) {
      await db.execute(
        'ALTER TABLE budgets ADD COLUMN rebalance_start_key TEXT',
      );
      await db.execute(
        'ALTER TABLE budgets ADD COLUMN rebalance_end_month TEXT',
      );
      await db.execute(
        'ALTER TABLE budgets ADD COLUMN rebalance_daily_limit REAL NOT NULL DEFAULT 0',
      );
    }
  }

  Future<void> _attachLegacyBillsToPrimaryWallet(Database db) async {
    final primary = (await db.rawQuery('''
      SELECT id, name
      FROM wallets
      ORDER BY CASE WHEN lower(name) LIKE '%saving%' THEN 1 ELSE 0 END, id
      LIMIT 1
    ''')).firstOrNull;
    if (primary == null) return;

    await db.rawUpdate(
      '''
      UPDATE bills
      SET wallet_id = ?, wallet_name = ?
      WHERE wallet_id IS NULL
         OR NOT EXISTS (SELECT 1 FROM wallets WHERE wallets.id = bills.wallet_id)
      ''',
      [primary['id'], primary['name']],
    );
  }

  Future<void> _createSupportTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS audit_log(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        action TEXT NOT NULL,
        entity_type TEXT NOT NULL,
        description TEXT NOT NULL,
        before_json TEXT,
        after_json TEXT,
        created_at TEXT NOT NULL,
        undone INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS recurring_rules(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        amount REAL NOT NULL,
        type TEXT NOT NULL,
        category TEXT NOT NULL,
        wallet_id INTEGER NOT NULL,
        wallet_name TEXT NOT NULL,
        destination_wallet_id INTEGER,
        destination_wallet_name TEXT,
        note TEXT,
        frequency TEXT NOT NULL,
        next_run TEXT NOT NULL,
        is_active INTEGER NOT NULL DEFAULT 1
      )
    ''');
  }

  Future<void> _createBillsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS bills(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        amount REAL NOT NULL,
        due_day INTEGER NOT NULL,
        category TEXT NOT NULL,
        wallet_id INTEGER,
        wallet_name TEXT,
        is_active INTEGER NOT NULL DEFAULT 1,
        last_paid_month TEXT,
        created_at TEXT NOT NULL
      )
    ''');
  }

  Future<void> _createPayLaterTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS pay_later_plans(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        provider TEXT NOT NULL,
        item TEXT NOT NULL,
        principal REAL NOT NULL,
        fees REAL NOT NULL DEFAULT 0,
        installment_count INTEGER NOT NULL,
        first_due_date TEXT NOT NULL,
        wallet_id INTEGER NOT NULL,
        wallet_name TEXT NOT NULL,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS pay_later_installments(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        plan_id INTEGER NOT NULL,
        installment_number INTEGER NOT NULL,
        due_date TEXT NOT NULL,
        amount REAL NOT NULL,
        transaction_id INTEGER,
        paid_at TEXT,
        UNIQUE(plan_id, installment_number)
      )
    ''');
  }

  Future<List<WalletModel>> wallets() async {
    final db = await database;
    final rows = await db.query('wallets', orderBy: 'name ASC');
    return rows.map(WalletModel.fromMap).toList();
  }

  Future<int> saveWallet(WalletModel wallet) async {
    final db = await database;
    Map<String, Object?>? before;
    if (wallet.id != null) {
      before = (await db.query(
        'wallets',
        where: 'id = ?',
        whereArgs: [wallet.id],
        limit: 1,
      )).firstOrNull;
    }
    if (wallet.id == null) {
      final id = await db.insert('wallets', wallet.toMap()..remove('id'));
      final after = (await db.query(
        'wallets',
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      )).first;
      await _writeAudit(
        db,
        action: 'created',
        entityType: 'wallet',
        description: 'Created wallet: ${wallet.name}',
        after: after,
      );
      return id;
    }
    await db.update(
      'wallets',
      wallet.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: [wallet.id],
    );
    final after = (await db.query(
      'wallets',
      where: 'id = ?',
      whereArgs: [wallet.id],
      limit: 1,
    )).first;
    await _writeAudit(
      db,
      action: 'updated',
      entityType: 'wallet',
      description: 'Updated wallet: ${wallet.name}',
      before: before,
      after: after,
    );
    return wallet.id!;
  }

  Future<void> setWalletBalance(int walletId, double targetBalance) async {
    final db = await database;
    final rows = await db.query(
      'wallets',
      where: 'id = ?',
      whereArgs: [walletId],
      limit: 1,
    );
    if (rows.isEmpty) return;

    final txs = await db.query(
      'transactions',
      where: 'wallet_id = ? OR destination_wallet_id = ?',
      whereArgs: [walletId, walletId],
    );
    double transactionTotal = 0;
    for (final tx in txs) {
      transactionTotal += _walletEffect(tx, walletId);
    }
    await db.update(
      'wallets',
      {'base_balance': targetBalance - transactionTotal},
      where: 'id = ?',
      whereArgs: [walletId],
    );
    await recalculateWalletBalances();
  }

  Future<void> deleteWallet(int id) async {
    final db = await database;
    final before = (await db.query(
      'wallets',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    )).firstOrNull;
    await db.delete(
      'transactions',
      where: 'wallet_id = ? OR destination_wallet_id = ?',
      whereArgs: [id, id],
    );
    await db.delete('wallets', where: 'id = ?', whereArgs: [id]);
    if (before != null) {
      await _writeAudit(
        db,
        action: 'deleted',
        entityType: 'wallet',
        description: 'Deleted wallet: ${before['name']}',
        before: before,
      );
    }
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
    late int id;
    await db.transaction((txn) async {
      Map<String, Object?>? before;
      if (tx.id != null) {
        final rows = await txn.query(
          'transactions',
          where: 'id = ?',
          whereArgs: [tx.id],
          limit: 1,
        );
        before = rows.firstOrNull;
      }
      id = tx.id == null ? await txn.insert('transactions', data) : tx.id!;
      if (tx.id != null) {
        await txn.update(
          'transactions',
          data,
          where: 'id = ?',
          whereArgs: [tx.id],
        );
      }
      final after = (await txn.query(
        'transactions',
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      )).first;
      await _writeAudit(
        txn,
        action: before == null ? 'created' : 'updated',
        entityType: 'transaction',
        description:
            '${tx.isAdjustment
                ? 'Balance adjustment'
                : tx.isTransfer
                ? 'Transfer'
                : tx.isIncome
                ? 'Income'
                : 'Expense'}: ${tx.note.isEmpty ? tx.category : tx.note}',
        before: before,
        after: after,
      );
    });
    await recalculateWalletBalances();
    return id;
  }

  Future<void> deleteTransaction(int id) async {
    final db = await database;
    await db.transaction((txn) async {
      final rows = await txn.query(
        'transactions',
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isEmpty) return;
      final tx = TransactionModel.fromMap(rows.first);
      await txn.update(
        'pay_later_installments',
        {'transaction_id': null, 'paid_at': null},
        where: 'transaction_id = ?',
        whereArgs: [id],
      );
      await txn.delete('transactions', where: 'id = ?', whereArgs: [id]);
      final billId = rows.first['bill_id'] as int?;
      if (billId != null) {
        await _refreshBillPaymentState(txn, billId);
      }
      await _writeAudit(
        txn,
        action: 'deleted',
        entityType: 'transaction',
        description:
            'Deleted ${tx.isTransfer
                ? 'transfer'
                : tx.isIncome
                ? 'income'
                : 'expense'}: ${tx.note.isEmpty ? tx.category : tx.note}',
        before: rows.first,
      );
    });
    await recalculateWalletBalances();
  }

  Future<List<AuditEntry>> auditEntries() async {
    final db = await database;
    final rows = await db.query(
      'audit_log',
      orderBy: 'created_at DESC, id DESC',
    );
    return rows.map(AuditEntry.fromMap).toList();
  }

  Future<bool> undoAudit(int auditId) async {
    final db = await database;
    var changed = false;
    await db.transaction((txn) async {
      final rows = await txn.query(
        'audit_log',
        where: 'id = ? AND undone = 0',
        whereArgs: [auditId],
        limit: 1,
      );
      if (rows.isEmpty) return;
      final audit = AuditEntry.fromMap(rows.first);
      if (!audit.canUndo) return;
      final before = audit.beforeData;
      final after = audit.afterData;
      if (audit.action == 'created' && after != null) {
        await txn.delete(
          'transactions',
          where: 'id = ?',
          whereArgs: [after['id']],
        );
      } else if (audit.action == 'deleted' && before != null) {
        await txn.insert(
          'transactions',
          before,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      } else if (audit.action == 'updated' && before != null) {
        final data = Map<String, Object?>.from(before)..remove('id');
        await txn.update(
          'transactions',
          data,
          where: 'id = ?',
          whereArgs: [before['id']],
        );
      } else {
        return;
      }
      final billIds = {before?['bill_id'], after?['bill_id']}.whereType<int>();
      for (final billId in billIds) {
        await _refreshBillPaymentState(txn, billId);
      }
      await txn.update(
        'audit_log',
        {'undone': 1},
        where: 'id = ?',
        whereArgs: [auditId],
      );
      changed = true;
    });
    if (changed) await recalculateWalletBalances();
    return changed;
  }

  Future<void> _refreshBillPaymentState(DatabaseExecutor db, int billId) async {
    final payments = await db.query(
      'transactions',
      columns: ['date'],
      where: 'bill_id = ? AND type = ?',
      whereArgs: [billId, 'expense'],
      orderBy: 'date DESC',
      limit: 1,
    );
    final lastPaidMonth = payments.isEmpty
        ? null
        : (payments.first['date'] as String).substring(0, 7);
    await db.update(
      'bills',
      {'last_paid_month': lastPaidMonth},
      where: 'id = ?',
      whereArgs: [billId],
    );
  }

  Future<void> _writeAudit(
    DatabaseExecutor db, {
    required String action,
    required String entityType,
    required String description,
    Map<String, Object?>? before,
    Map<String, Object?>? after,
  }) async {
    await db.insert(
      'audit_log',
      AuditEntry(
        action: action,
        entityType: entityType,
        description: description,
        beforeData: before,
        afterData: after,
        createdAt: DateTime.now(),
      ).toMap()..remove('id'),
    );
  }

  Future<List<BudgetModel>> budgets() async {
    final db = await database;
    final rows = await db.query('budgets', orderBy: 'month DESC, category ASC');
    return rows.map(BudgetModel.fromMap).toList();
  }

  Future<int> saveBudget(BudgetModel budget) async {
    final db = await database;
    final data = budget.toMap()..remove('id');
    final storedCategory = budget.category ?? '';
    final recurringValue = budget.isRecurring ? 1 : 0;
    final matchPeriod = budget.isRecurring ? '' : ' AND month = ?';
    final matches = await db.query(
      'budgets',
      columns: ['id'],
      where:
          'period_type = ? AND category = ? AND is_recurring = ?$matchPeriod',
      whereArgs: [
        budget.periodType,
        storedCategory,
        recurringValue,
        if (!budget.isRecurring) budget.periodKey,
      ],
      orderBy: 'id DESC',
      limit: 1,
    );

    if (budget.id == null) {
      if (matches.isNotEmpty) {
        final id = matches.first['id'] as int;
        await db.update('budgets', data, where: 'id = ?', whereArgs: [id]);
        return id;
      }
      return db.insert('budgets', data);
    }

    if (matches.isNotEmpty && matches.first['id'] != budget.id) {
      await db.delete(
        'budgets',
        where: 'id = ?',
        whereArgs: [matches.first['id']],
      );
    }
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
    final before = goal.id == null
        ? null
        : (await db.query(
            'goals',
            where: 'id = ?',
            whereArgs: [goal.id],
            limit: 1,
          )).firstOrNull;
    final id = goal.id ?? await db.insert('goals', data);
    if (goal.id != null) {
      await db.update('goals', data, where: 'id = ?', whereArgs: [goal.id]);
    }
    final after = (await db.query(
      'goals',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    )).first;
    await _writeAudit(
      db,
      action: before == null ? 'created' : 'updated',
      entityType: 'goal',
      description:
          '${before == null ? 'Created' : 'Updated'} goal: ${goal.name}',
      before: before,
      after: after,
    );
    return id;
  }

  Future<void> deleteGoal(int id) async {
    final db = await database;
    final before = (await db.query(
      'goals',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    )).firstOrNull;
    await db.delete('goals', where: 'id = ?', whereArgs: [id]);
    if (before != null) {
      await _writeAudit(
        db,
        action: 'deleted',
        entityType: 'goal',
        description: 'Deleted goal: ${before['name']}',
        before: before,
      );
    }
  }

  Future<List<BillModel>> bills() async {
    final db = await database;
    final rows = await db.query('bills', orderBy: 'due_day ASC, name ASC');
    return rows.map(BillModel.fromMap).toList();
  }

  Future<int> saveBill(BillModel bill) async {
    final db = await database;
    final data = bill.toMap()..remove('id');
    final before = bill.id == null
        ? null
        : (await db.query(
            'bills',
            where: 'id = ?',
            whereArgs: [bill.id],
            limit: 1,
          )).firstOrNull;
    final id = bill.id ?? await db.insert('bills', data);
    if (bill.id != null) {
      await db.update('bills', data, where: 'id = ?', whereArgs: [bill.id]);
    }
    final after = (await db.query(
      'bills',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    )).first;
    await _writeAudit(
      db,
      action: before == null ? 'created' : 'updated',
      entityType: 'bill',
      description:
          '${before == null ? 'Created' : 'Updated'} bill: ${bill.name}',
      before: before,
      after: after,
    );
    return id;
  }

  Future<void> deleteBill(int id) async {
    final db = await database;
    final before = (await db.query(
      'bills',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    )).firstOrNull;
    await db.delete('bills', where: 'id = ?', whereArgs: [id]);
    if (before != null) {
      await _writeAudit(
        db,
        action: 'deleted',
        entityType: 'bill',
        description: 'Deleted bill: ${before['name']}',
        before: before,
      );
    }
  }

  Future<bool> payBill(int id, DateTime date) async {
    final db = await database;
    final currentMonth =
        '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}';
    var paid = false;
    await db.transaction((txn) async {
      final rows = await txn.query(
        'bills',
        where:
            'id = ? AND is_active = 1 AND wallet_id IS NOT NULL AND (last_paid_month IS NULL OR last_paid_month != ?)',
        whereArgs: [id, currentMonth],
      );
      for (final row in rows) {
        final bill = BillModel.fromMap(row);
        if (bill.createdAt.isAfter(date)) continue;
        final data = <String, Object?>{
          'amount': bill.amount,
          'type': 'expense',
          'category': bill.category,
          'wallet_id': bill.walletId,
          'wallet_name': bill.walletName ?? '',
          'note': bill.name,
          'date': date.toIso8601String(),
          'exclude_from_budget': 1,
          'budget_spread_type': null,
          'budget_installments': 1,
          'bill_id': bill.id,
        };
        final transactionId = await txn.insert('transactions', data);
        await _writeAudit(
          txn,
          action: 'created',
          entityType: 'transaction',
          description: 'Bill payment: ${bill.name}',
          after: {...data, 'id': transactionId},
        );
        await txn.update(
          'bills',
          {'last_paid_month': currentMonth},
          where: 'id = ?',
          whereArgs: [bill.id],
        );
        paid = true;
      }
    });
    if (paid) await recalculateWalletBalances();
    return paid;
  }

  Future<List<PayLaterModel>> payLaterPlans() async {
    final db = await database;
    final rows = await db.query(
      'pay_later_plans',
      orderBy: 'is_active DESC, first_due_date ASC, provider ASC',
    );
    return rows.map(PayLaterModel.fromMap).toList();
  }

  Future<List<PayLaterInstallment>> payLaterInstallments() async {
    final db = await database;
    final rows = await db.query(
      'pay_later_installments',
      orderBy: 'due_date ASC, installment_number ASC',
    );
    return rows.map(PayLaterInstallment.fromMap).toList();
  }

  Future<int> savePayLater(PayLaterModel plan) async {
    if (plan.id != null) {
      throw ArgumentError('Editing PayLater plans is not supported yet.');
    }
    final db = await database;
    late int id;
    await db.transaction((txn) async {
      id = await txn.insert('pay_later_plans', plan.toMap()..remove('id'));
      final totalCents = (plan.totalRepayable * 100).round();
      final baseCents = totalCents ~/ plan.installmentCount;
      final remainder = totalCents % plan.installmentCount;
      for (var index = 0; index < plan.installmentCount; index++) {
        final amountCents = baseCents + (index < remainder ? 1 : 0);
        await txn.insert('pay_later_installments', {
          'plan_id': id,
          'installment_number': index + 1,
          'due_date': _addMonthsClamped(
            plan.firstDueDate,
            index,
          ).toIso8601String(),
          'amount': amountCents / 100,
        });
      }
      final after = (await txn.query(
        'pay_later_plans',
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      )).first;
      await _writeAudit(
        txn,
        action: 'created',
        entityType: 'pay_later',
        description: 'Created PayLater: ${plan.provider} · ${plan.item}',
        after: after,
      );
    });
    return id;
  }

  Future<void> deletePayLater(int id) async {
    final db = await database;
    await db.transaction((txn) async {
      final before = (await txn.query(
        'pay_later_plans',
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      )).firstOrNull;
      await txn.delete(
        'pay_later_installments',
        where: 'plan_id = ?',
        whereArgs: [id],
      );
      await txn.delete('pay_later_plans', where: 'id = ?', whereArgs: [id]);
      if (before != null) {
        await _writeAudit(
          txn,
          action: 'deleted',
          entityType: 'pay_later',
          description:
              'Deleted PayLater: ${before['provider']} · ${before['item']}',
          before: before,
        );
      }
    });
  }

  Future<void> setPayLaterActive(int id, bool active) async {
    final db = await database;
    await db.update(
      'pay_later_plans',
      {'is_active': active ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<bool> payNextPayLaterInstallment(int planId, DateTime paidAt) async {
    final db = await database;
    var paid = false;
    await db.transaction((txn) async {
      final plans = await txn.query(
        'pay_later_plans',
        where: 'id = ?',
        whereArgs: [planId],
        limit: 1,
      );
      final installments = await txn.query(
        'pay_later_installments',
        where: 'plan_id = ? AND transaction_id IS NULL',
        whereArgs: [planId],
        orderBy: 'installment_number ASC',
        limit: 1,
      );
      if (plans.isEmpty || installments.isEmpty) return;
      final plan = PayLaterModel.fromMap(plans.first);
      final item = PayLaterInstallment.fromMap(installments.first);
      final transactionId = await txn.insert('transactions', {
        'amount': item.amount,
        'type': 'expense',
        'category': 'Shopping',
        'wallet_id': plan.walletId,
        'wallet_name': plan.walletName,
        'note': '${plan.provider} · ${plan.item} (${item.number})',
        'date': paidAt.toIso8601String(),
        'exclude_from_budget': 0,
        'budget_installments': 1,
        'pay_later_installment_id': item.id,
      });
      await txn.update(
        'pay_later_installments',
        {'transaction_id': transactionId, 'paid_at': paidAt.toIso8601String()},
        where: 'id = ?',
        whereArgs: [item.id],
      );
      paid = true;
    });
    if (paid) await recalculateWalletBalances();
    return paid;
  }

  Future<int> processDuePayLater(DateTime date) async {
    final db = await database;
    final through = DateTime(date.year, date.month, date.day, 23, 59, 59);
    var processed = 0;
    await db.transaction((txn) async {
      final rows = await txn.rawQuery(
        '''
        SELECT i.*, p.provider, p.item, p.wallet_id, p.wallet_name
        FROM pay_later_installments i
        JOIN pay_later_plans p ON p.id = i.plan_id
        WHERE p.is_active = 1
          AND i.transaction_id IS NULL
          AND i.due_date <= ?
        ORDER BY i.due_date ASC
      ''',
        [through.toIso8601String()],
      );
      for (final row in rows) {
        final installmentId = row['id'] as int;
        final transactionId = await txn.insert('transactions', {
          'amount': (row['amount'] as num).toDouble(),
          'type': 'expense',
          'category': 'Shopping',
          'wallet_id': row['wallet_id'],
          'wallet_name': row['wallet_name'],
          'note':
              '${row['provider']} · ${row['item']} (${row['installment_number']})',
          'date': row['due_date'],
          'exclude_from_budget': 0,
          'budget_installments': 1,
          'pay_later_installment_id': installmentId,
        });
        await txn.update(
          'pay_later_installments',
          {
            'transaction_id': transactionId,
            'paid_at': DateTime.now().toIso8601String(),
          },
          where: 'id = ?',
          whereArgs: [installmentId],
        );
        processed++;
      }
    });
    if (processed > 0) await recalculateWalletBalances();
    return processed;
  }

  DateTime _addMonthsClamped(DateTime source, int months) {
    final first = DateTime(source.year, source.month + months, 1);
    final lastDay = DateTime(first.year, first.month + 1, 0).day;
    return DateTime(
      first.year,
      first.month,
      source.day.clamp(1, lastDay),
      source.hour,
      source.minute,
    );
  }

  Future<List<RecurringRule>> recurringRules() async {
    final db = await database;
    final rows = await db.query(
      'recurring_rules',
      orderBy: 'is_active DESC, next_run ASC, name ASC',
    );
    return rows.map(RecurringRule.fromMap).toList();
  }

  Future<int> saveRecurringRule(RecurringRule rule) async {
    final db = await database;
    final data = rule.toMap()..remove('id');
    final before = rule.id == null
        ? null
        : (await db.query(
            'recurring_rules',
            where: 'id = ?',
            whereArgs: [rule.id],
            limit: 1,
          )).firstOrNull;
    final id = rule.id ?? await db.insert('recurring_rules', data);
    if (rule.id != null) {
      await db.update(
        'recurring_rules',
        data,
        where: 'id = ?',
        whereArgs: [rule.id],
      );
    }
    final after = (await db.query(
      'recurring_rules',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    )).first;
    await _writeAudit(
      db,
      action: before == null ? 'created' : 'updated',
      entityType: 'recurring',
      description:
          '${before == null ? 'Created' : 'Updated'} recurring rule: ${rule.name}',
      before: before,
      after: after,
    );
    return id;
  }

  Future<void> deleteRecurringRule(int id) async {
    final db = await database;
    final before = (await db.query(
      'recurring_rules',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    )).firstOrNull;
    await db.delete('recurring_rules', where: 'id = ?', whereArgs: [id]);
    if (before != null) {
      await _writeAudit(
        db,
        action: 'deleted',
        entityType: 'recurring',
        description: 'Deleted recurring rule: ${before['name']}',
        before: before,
      );
    }
  }

  Future<int> processDueRecurring(DateTime date) async {
    final db = await database;
    final today = DateTime(date.year, date.month, date.day, 23, 59, 59);
    var processed = 0;
    await db.transaction((txn) async {
      final rows = await txn.query(
        'recurring_rules',
        where: 'is_active = 1 AND next_run <= ?',
        whereArgs: [today.toIso8601String()],
      );
      for (final row in rows) {
        var rule = RecurringRule.fromMap(row);
        var safety = 0;
        while (!rule.nextRun.isAfter(today) && safety < 120) {
          final transaction = TransactionModel(
            amount: rule.amount,
            type: rule.type,
            category: rule.category,
            walletId: rule.walletId,
            walletName: rule.walletName,
            destinationWalletId: rule.destinationWalletId,
            destinationWalletName: rule.destinationWalletName,
            note: rule.note.isEmpty ? rule.name : rule.note,
            date: rule.nextRun,
            excludeFromBudget: rule.isTransfer,
          );
          final id = await txn.insert(
            'transactions',
            transaction.toMap()..remove('id'),
          );
          final after = (await txn.query(
            'transactions',
            where: 'id = ?',
            whereArgs: [id],
            limit: 1,
          )).first;
          await _writeAudit(
            txn,
            action: 'created',
            entityType: 'transaction',
            description: 'Recurring: ${rule.name}',
            after: after,
          );
          processed++;
          safety++;
          rule = rule.copyWith(nextRun: rule.nextOccurrence());
        }
        await txn.update(
          'recurring_rules',
          {'next_run': rule.nextRun.toIso8601String()},
          where: 'id = ?',
          whereArgs: [rule.id],
        );
      }
    });
    if (processed > 0) await recalculateWalletBalances();
    return processed;
  }

  Future<Map<String, Object?>> exportData() async {
    final db = await database;
    const tables = [
      'wallets',
      'transactions',
      'budgets',
      'goals',
      'bills',
      'pay_later_plans',
      'pay_later_installments',
      'recurring_rules',
      'audit_log',
    ];
    final data = <String, Object?>{
      'format': 'budgy-backup',
      'formatVersion': 1,
      'exportedAt': DateTime.now().toIso8601String(),
    };
    for (final table in tables) {
      data[table] = await db.query(table);
    }
    return data;
  }

  Future<void> importData(Map<String, Object?> data) async {
    if (data['format'] != 'budgy-backup' || data['formatVersion'] != 1) {
      throw const FormatException('This is not a supported Budgy backup.');
    }
    final db = await database;
    const requiredTables = [
      'wallets',
      'transactions',
      'budgets',
      'goals',
      'bills',
      'recurring_rules',
      'audit_log',
    ];
    const optionalTables = ['pay_later_plans', 'pay_later_installments'];
    for (final table in requiredTables) {
      if (data[table] is! List) {
        throw FormatException('Backup is missing $table data.');
      }
    }
    final tables = [...requiredTables, ...optionalTables];
    await db.transaction((txn) async {
      for (final table in tables.reversed) {
        await txn.delete(table);
      }
      for (final table in tables) {
        for (final raw in (data[table] as List? ?? const [])) {
          await txn.insert(
            table,
            Map<String, Object?>.from(raw as Map),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }
    });
    await recalculateWalletBalances();
  }

  Future<void> resetAll() async {
    final db = await database;
    await db.delete('transactions');
    await db.delete('budgets');
    await db.delete('goals');
    await db.delete('bills');
    await db.delete('pay_later_installments');
    await db.delete('pay_later_plans');
    await db.delete('wallets');
    await db.delete('recurring_rules');
    await db.delete('audit_log');
    final now = DateTime.now().toIso8601String();
    for (final name in defaultWallets) {
      await db.insert('wallets', {
        'name': name,
        'base_balance': 0.0,
        'balance': 0.0,
        'created_at': now,
      });
    }
  }

  Future<void> recalculateWalletBalances() async {
    final db = await database;
    await _recalculateWalletBalances(db);
  }

  Future<void> _recalculateWalletBalances(Database db) async {
    final wallets = await db.query('wallets');
    for (final wallet in wallets) {
      final id = wallet['id'] as int;
      double balance = (wallet['base_balance'] as num? ?? 0).toDouble();
      final rows = await db.query(
        'transactions',
        where: 'wallet_id = ? OR destination_wallet_id = ?',
        whereArgs: [id, id],
      );
      for (final row in rows) {
        balance += _walletEffect(row, id);
      }
      await db.update(
        'wallets',
        {'balance': balance},
        where: 'id = ?',
        whereArgs: [id],
      );
    }
  }

  double _walletEffect(Map<String, Object?> transaction, int walletId) {
    return TransactionModel.fromMap(transaction).effectOnWallet(walletId);
  }
}
