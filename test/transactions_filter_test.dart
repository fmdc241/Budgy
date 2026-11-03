import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:budgy/models/transaction_model.dart';
import 'package:budgy/providers/app_provider.dart';
import 'package:budgy/screens/transactions_screen.dart';

void main() {
  testWidgets('transactions switch between this month and last month', (
    tester,
  ) async {
    final now = DateTime.now();
    final app = AppProvider();
    app.transactions = [
      _expense('Current month purchase', DateTime(now.year, now.month, 5)),
      _expense('Previous month purchase', DateTime(now.year, now.month - 1, 5)),
    ];

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: app,
        child: const MaterialApp(home: TransactionsScreen()),
      ),
    );

    expect(find.text('Current month purchase'), findsOneWidget);
    expect(find.text('Previous month purchase'), findsNothing);

    await tester.tap(find.text('Last month'));
    await tester.pumpAndSettle();

    expect(find.text('Current month purchase'), findsNothing);
    expect(find.text('Previous month purchase'), findsOneWidget);
  });
}

TransactionModel _expense(String note, DateTime date) => TransactionModel(
  id: note.hashCode,
  amount: 100,
  type: 'expense',
  category: 'Food',
  walletId: 1,
  walletName: 'Cash',
  note: note,
  date: date,
);
