import 'package:budgy/models/bill_model.dart';
import 'package:budgy/providers/app_provider.dart';
import 'package:budgy/screens/bills_screen.dart';
import 'package:budgy/utils/date_formatter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _ManualPaymentApp extends AppProvider {
  int payments = 0;

  @override
  Future<bool> payBill(int id) async {
    payments++;
    bills = [bills.single.copyWith(lastPaidMonth: monthKey(DateTime.now()))];
    notifyListeners();
    return true;
  }
}

void main() {
  testWidgets('an overdue bill waits until Mark as paid is tapped', (
    tester,
  ) async {
    final app = _ManualPaymentApp();
    app.bills = [
      BillModel(
        id: 1,
        name: 'Internet',
        amount: 1500,
        dueDay: 1,
        category: 'Bills',
        walletId: 1,
        walletName: 'Cash',
        createdAt: DateTime(2020),
      ),
    ];
    await tester.pumpWidget(
      ChangeNotifierProvider<AppProvider>.value(
        value: app,
        child: const MaterialApp(home: BillsScreen()),
      ),
    );
    expect(app.payments, 0);
    await tester.tap(find.text('Internet (Unpaid)'));
    await tester.pumpAndSettle();
    expect(app.payments, 0);
    await tester.tap(find.text('Mark as paid'));
    await tester.pumpAndSettle();
    expect(app.payments, 1);
    expect(find.text('Internet (Paid this month)'), findsOneWidget);
    await tester.tap(find.text('Internet (Paid this month)'));
    await tester.pumpAndSettle();
    expect(find.text('Mark as paid'), findsNothing);
  });
}
