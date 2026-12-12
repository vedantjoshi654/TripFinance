/// Integer-paise money utilities.
///
/// Money is never stored or calculated as a double. Formatting and parsing
/// operate on integer paise so the dashboard, lists and PDF always agree.
library;

const int maxMoneyPaise = 999999999999; // ₹99,99,99,999.99

class MoneyParseException implements Exception {
  const MoneyParseException(this.message);
  final String message;
  @override
  String toString() => message;
}

String formatPaise(int paise, {bool symbol = true, bool plus = false}) {
  final negative = paise < 0;
  final absolute = paise.abs();
  final rupees = absolute ~/ 100;
  final fraction = (absolute % 100).toString().padLeft(2, '0');
  final digits = rupees.toString();

  String grouped;
  if (digits.length <= 3) {
    grouped = digits;
  } else {
    final lastThree = digits.substring(digits.length - 3);
    var rest = digits.substring(0, digits.length - 3);
    final parts = <String>[];
    while (rest.length > 2) {
      parts.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) parts.insert(0, rest);
    grouped = '${parts.join(',')},$lastThree';
  }

  final sign = negative ? '-' : (plus && paise > 0 ? '+' : '');
  return '$sign${symbol ? '₹' : ''}$grouped.$fraction';
}

/// Parses a user-entered rupee amount into paise. Throws a friendly error.
int parseMoneyToPaise(String input) {
  var value = input.trim();
  if (value.isEmpty) {
    throw const MoneyParseException('Enter an amount.');
  }
  value = value
      .replaceAll('₹', '')
      .replaceAll('Rs.', '')
      .replaceAll('Rs', '')
      .replaceAll('INR', '')
      .replaceAll(',', '')
      .replaceAll('\u00A0', '')
      .replaceAll('\u202F', '')
      .replaceAll(' ', '')
      .trim();

  if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(value)) {
    throw const MoneyParseException('Use numbers with up to two decimals.');
  }

  final parts = value.split('.');
  final rupees = int.tryParse(parts.first);
  if (rupees == null) {
    throw const MoneyParseException('Enter a valid amount.');
  }
  final paisePart = parts.length == 2
      ? int.parse(parts[1].padRight(2, '0'))
      : 0;
  final total = rupees * 100 + paisePart;
  if (total <= 0) {
    throw const MoneyParseException('Amount must be greater than ₹0.00.');
  }
  if (total > maxMoneyPaise) {
    throw const MoneyParseException('Amount is too large.');
  }
  return total;
}

/// Returns tenths of a percent, e.g. 754 for 75.4%.
int usedPercentTenths(int spentPaise, int givenPaise) {
  if (givenPaise <= 0) return 0;
  return (spentPaise * 1000) ~/ givenPaise;
}

String formatPercentTenths(int tenths) {
  final whole = tenths ~/ 10;
  final decimal = tenths % 10;
  return '$whole.$decimal%';
}
