import 'package:flutter_test/flutter_test.dart';

import 'package:budgy/utils/arithmetic_expression.dart';

void main() {
  group('amount calculator', () {
    test('adds several daily expenses', () {
      expect(evaluateArithmeticExpression('120+350+99.50'), 569.50);
    });

    test('respects multiplication and division precedence', () {
      expect(evaluateArithmeticExpression('100+25×4-20÷2'), 190);
    });

    test('rejects invalid calculations', () {
      expect(
        () => evaluateArithmeticExpression('100+'),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => evaluateArithmeticExpression('100÷0'),
        throwsA(isA<FormatException>()),
      );
    });
  });
}
