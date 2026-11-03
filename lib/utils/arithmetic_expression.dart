double evaluateArithmeticExpression(String expression) {
  final parser = _ExpressionParser(
    expression.replaceAll('×', '*').replaceAll('÷', '/'),
  );
  final value = parser.parseExpression();
  parser.skipSpaces();
  if (!parser.isAtEnd || !value.isFinite) {
    throw const FormatException('Invalid calculation');
  }
  return value;
}

class _ExpressionParser {
  _ExpressionParser(this.source);

  final String source;
  int index = 0;

  bool get isAtEnd => index >= source.length;

  void skipSpaces() {
    while (!isAtEnd && source[index] == ' ') {
      index++;
    }
  }

  double parseExpression() {
    var value = parseTerm();
    while (true) {
      skipSpaces();
      if (_take('+')) {
        value += parseTerm();
      } else if (_take('-')) {
        value -= parseTerm();
      } else {
        return value;
      }
    }
  }

  double parseTerm() {
    var value = parseNumber();
    while (true) {
      skipSpaces();
      if (_take('*')) {
        value *= parseNumber();
      } else if (_take('/')) {
        final divisor = parseNumber();
        if (divisor == 0) throw const FormatException('Cannot divide by zero');
        value /= divisor;
      } else {
        return value;
      }
    }
  }

  double parseNumber() {
    skipSpaces();
    var sign = 1.0;
    if (_take('-')) sign = -1;
    if (_take('+')) sign = 1;
    skipSpaces();

    final start = index;
    var decimalSeen = false;
    while (!isAtEnd) {
      final character = source[index];
      if (character == '.') {
        if (decimalSeen) break;
        decimalSeen = true;
        index++;
      } else if (_isDigit(character)) {
        index++;
      } else {
        break;
      }
    }
    if (start == index) throw const FormatException('Enter a number');
    final value = double.tryParse(source.substring(start, index));
    if (value == null) throw const FormatException('Invalid number');
    return sign * value;
  }

  bool _take(String character) {
    if (!isAtEnd && source[index] == character) {
      index++;
      return true;
    }
    return false;
  }

  bool _isDigit(String character) {
    final code = character.codeUnitAt(0);
    return code >= 48 && code <= 57;
  }
}
