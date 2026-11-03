import 'package:flutter/material.dart';

import '../utils/arithmetic_expression.dart';
import '../utils/currency_formatter.dart';

Future<double?> showAmountCalculator(
  BuildContext context, {
  double? initialValue,
}) => showModalBottomSheet<double>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => _AmountCalculator(initialValue: initialValue),
);

class _AmountCalculator extends StatefulWidget {
  const _AmountCalculator({this.initialValue});

  final double? initialValue;

  @override
  State<_AmountCalculator> createState() => _AmountCalculatorState();
}

class _AmountCalculatorState extends State<_AmountCalculator> {
  late String expression;
  double? result;
  String? error;

  static const buttons = [
    'C',
    '⌫',
    '÷',
    '×',
    '7',
    '8',
    '9',
    '-',
    '4',
    '5',
    '6',
    '+',
    '1',
    '2',
    '3',
    '=',
    '0',
    '00',
    '.',
    '',
  ];

  @override
  void initState() {
    super.initState();
    expression = widget.initialValue == null || widget.initialValue == 0
        ? ''
        : _plainNumber(widget.initialValue!);
    _calculate(showError: false);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(18, 0, 18, 18 + bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Amount calculator',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            const Text(
              'Combine today’s costs and save them as one transaction.',
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    expression.isEmpty ? '0' : expression,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    error ?? (result == null ? '—' : money(result!)),
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: error == null
                          ? Theme.of(context).colorScheme.primary
                          : Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 1.7,
              ),
              itemCount: buttons.length,
              itemBuilder: (_, index) {
                final label = buttons[index];
                final isOperator = const [
                  '+',
                  '-',
                  '×',
                  '÷',
                  '=',
                ].contains(label);
                return FilledButton.tonal(
                  style: FilledButton.styleFrom(
                    backgroundColor: isOperator
                        ? Theme.of(context).colorScheme.primaryContainer
                        : null,
                    padding: EdgeInsets.zero,
                  ),
                  onPressed: label.isEmpty ? null : () => _press(label),
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: result != null && result! > 0
                  ? () => Navigator.pop(context, result)
                  : null,
              icon: const Icon(Icons.check_rounded),
              label: Text(
                result == null ? 'Use total' : 'Use ${money(result!)}',
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _press(String label) {
    setState(() {
      error = null;
      if (label == 'C') {
        expression = '';
        result = null;
        return;
      }
      if (label == '⌫') {
        if (expression.isNotEmpty) {
          expression = expression.substring(0, expression.length - 1);
        }
        _calculate(showError: false);
        return;
      }
      if (label == '=') {
        _calculate(showError: true);
        if (result != null) expression = _plainNumber(result!);
        return;
      }
      if (const ['+', '-', '×', '÷'].contains(label)) {
        if (expression.isEmpty) return;
        final last = expression[expression.length - 1];
        if (const ['+', '-', '×', '÷'].contains(last)) {
          expression =
              '${expression.substring(0, expression.length - 1)}$label';
        } else {
          expression += label;
        }
      } else {
        expression += label;
      }
      _calculate(showError: false);
    });
  }

  void _calculate({required bool showError}) {
    if (expression.isEmpty) {
      result = null;
      return;
    }
    try {
      result = evaluateArithmeticExpression(expression);
      error = null;
    } on FormatException catch (exception) {
      result = null;
      if (showError) error = exception.message.toString();
    }
  }

  static String _plainNumber(double value) => value == value.roundToDouble()
      ? value.toInt().toString()
      : value
            .toStringAsFixed(2)
            .replaceFirst(RegExp(r'0+$'), '')
            .replaceFirst(RegExp(r'\.$'), '');
}
