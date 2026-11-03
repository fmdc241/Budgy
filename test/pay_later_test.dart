import 'package:budgy/models/pay_later_model.dart';
import 'package:budgy/models/wallet_model.dart';
import 'package:budgy/providers/app_provider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('only unpaid PayLater installments in target month are reserved', () {
    final app = AppProvider();
    app.wallets = [
      WalletModel(
        id: 1,
        name: 'GCash',
        baseBalance: 10000,
        balance: 10000,
        createdAt: DateTime(2026, 9, 1),
      ),
    ];
    app.payLaterPlans = [
      PayLaterModel(
        id: 7,
        provider: 'SPayLater',
        item: 'Phone',
        principal: 3000,
        fees: 300,
        installmentCount: 3,
        firstDueDate: DateTime(2026, 9, 15),
        walletId: 1,
        walletName: 'GCash',
        createdAt: DateTime(2026, 9, 1),
      ),
    ];
    app.payLaterInstallments = [
      PayLaterInstallment(
        id: 1,
        planId: 7,
        number: 1,
        dueDate: DateTime(2026, 9, 15),
        amount: 1100,
      ),
      PayLaterInstallment(
        id: 2,
        planId: 7,
        number: 2,
        dueDate: DateTime(2026, 10, 15),
        amount: 1100,
      ),
      PayLaterInstallment(
        id: 3,
        planId: 7,
        number: 3,
        dueDate: DateTime(2026, 11, 15),
        amount: 1100,
      ),
    ];

    expect(app.reservedPayLaterForWallet(1, DateTime(2026, 9, 10)), 1100);
    expect(app.availableBalanceForWallet(1, DateTime(2026, 9, 10)), 8900);
    expect(app.totalPayLaterOutstanding, 3300);
  });

  test('paid installments are neither reserved nor outstanding', () {
    final app = AppProvider();
    app.wallets = [
      WalletModel(
        id: 1,
        name: 'Cash',
        baseBalance: 5000,
        balance: 3900,
        createdAt: DateTime(2026, 9, 1),
      ),
    ];
    app.payLaterPlans = [
      PayLaterModel(
        id: 8,
        provider: 'LazPayLater',
        item: 'Shoes',
        principal: 1100,
        fees: 0,
        installmentCount: 1,
        firstDueDate: DateTime(2026, 9, 10),
        walletId: 1,
        walletName: 'Cash',
        createdAt: DateTime(2026, 9, 1),
      ),
    ];
    app.payLaterInstallments = [
      PayLaterInstallment(
        id: 4,
        planId: 8,
        number: 1,
        dueDate: DateTime(2026, 9, 10),
        amount: 1100,
        transactionId: 99,
        paidAt: DateTime(2026, 9, 10),
      ),
    ];

    expect(app.reservedPayLaterForWallet(1, DateTime(2026, 9, 10)), 0);
    expect(app.totalPayLaterOutstanding, 0);
  });
}
