import 'package:budgy/models/bill_model.dart';
import 'package:budgy/models/transaction_model.dart';
import 'package:budgy/models/wallet_model.dart';
import 'package:budgy/providers/app_provider.dart';
import 'package:flutter_test/flutter_test.dart';

class _ReconcileApp extends AppProvider {
  TransactionModel? adjustment;

  @override
  Future<void> saveAutomaticBackup() async {}

  @override
  Future<void> saveTransaction(TransactionModel tx) async {
    adjustment = tx;
    wallets = wallets
        .map((w) => w.copyWith(balance: w.balance + tx.effectOnWallet(w.id!)))
        .toList();
  }
}

void main() {
  late _ReconcileApp app;
  late WalletModel wallet;
  setUp(() {
    app = _ReconcileApp();
    wallet = WalletModel(
      id: 1,
      name: 'Cash',
      balance: 10000,
      createdAt: DateTime(2020),
    );
    app.wallets = [wallet];
    app.bills = [
      BillModel(
        id: 1,
        name: 'Rent',
        amount: 2000,
        dueDay: 20,
        category: 'Bills',
        walletId: 1,
        createdAt: DateTime(2020),
      ),
    ];
  });

  test(
    'matching real balance creates no adjustment despite unpaid bills',
    () async {
      expect(app.totalBalance, 8000);
      expect(await app.reconcileWallet(wallet, 10000), 0);
      expect(app.adjustment, isNull);
      expect(app.totalBalance, 8000);
    },
  );

  test(
    'reconciliation reduces actual funds and reserves payments once',
    () async {
      expect(await app.reconcileWallet(wallet, 9000), -1000);
      expect(app.adjustment!.type, 'adjustment_out');
      expect(app.adjustment!.amount, 1000);
      expect(app.adjustment!.excludeFromBudget, isTrue);
      expect(app.spendableBalanceBeforeBills, 9000);
      expect(app.totalBalance, 7000);
    },
  );

  test(
    'reconciliation increases actual funds by only the real difference',
    () async {
      expect(await app.reconcileWallet(wallet, 10500), 500);
      expect(app.adjustment!.type, 'adjustment_in');
      expect(app.adjustment!.amount, 500);
      expect(app.spendableBalanceBeforeBills, 10500);
      expect(app.totalBalance, 8500);
    },
  );
}
