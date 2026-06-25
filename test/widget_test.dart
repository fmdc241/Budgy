import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:budgy/main.dart';
import 'package:budgy/providers/app_provider.dart';

void main() {
  testWidgets('Budgy app starts', (WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppProvider(),
        child: const BudgyApp(),
      ),
    );

    expect(find.text('Budgy.'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1300));
  });
}
