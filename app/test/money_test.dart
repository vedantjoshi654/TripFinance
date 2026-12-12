import 'package:flutter_test/flutter_test.dart';
import 'package:tour_expense_tracker/core/money.dart';

void main() {
  group('Indian money formatting', () {
    test('formats paise with Indian digit grouping', () {
      expect(formatPaise(0), '₹0.00');
      expect(formatPaise(100), '₹1.00');
      expect(formatPaise(99999), '₹999.99');
      expect(formatPaise(100000), '₹1,000.00');
      expect(formatPaise(1234567), '₹12,345.67');
      expect(formatPaise(123456789), '₹12,34,567.89');
      expect(formatPaise(123456789012), '₹1,23,45,67,890.12');
    });

    test('keeps an explicit minus for negative values', () {
      expect(formatPaise(-30000), '-₹300.00');
      expect(formatPaise(-100), '-₹1.00');
      expect(formatPaise(-1), '-₹0.01');
    });

    test('optional plus sign only applies to positive values', () {
      expect(formatPaise(25000, plus: true), '+₹250.00');
      expect(formatPaise(-25000, plus: true), '-₹250.00');
      expect(formatPaise(0, plus: true), '₹0.00');
    });

    test('can omit the rupee symbol', () {
      expect(formatPaise(123456, symbol: false), '1,234.56');
    });
  });

  group('Money parsing', () {
    test('parses plain and grouped rupees', () {
      expect(parseMoneyToPaise('750'), 75000);
      expect(parseMoneyToPaise('750.5'), 75050);
      expect(parseMoneyToPaise('750.05'), 75005);
      expect(parseMoneyToPaise('1,23,456.78'), 12345678);
      expect(parseMoneyToPaise('₹ 1,000'), 100000);
      expect(parseMoneyToPaise('Rs. 99.90'), 9990);
      expect(parseMoneyToPaise('  42.00  '), 4200);
    });

    test('rejects zero, negatives and malformed input', () {
      expect(() => parseMoneyToPaise(''), throwsA(isA<MoneyParseException>()));
      expect(() => parseMoneyToPaise('0'), throwsA(isA<MoneyParseException>()));
      expect(() => parseMoneyToPaise('0.00'), throwsA(isA<MoneyParseException>()));
      expect(() => parseMoneyToPaise('-4'), throwsA(isA<MoneyParseException>()));
      expect(() => parseMoneyToPaise('750.'), throwsA(isA<MoneyParseException>()));
      expect(() => parseMoneyToPaise('.50'), throwsA(isA<MoneyParseException>()));
      expect(() => parseMoneyToPaise('1.234'), throwsA(isA<MoneyParseException>()));
      expect(() => parseMoneyToPaise('1.2.3'), throwsA(isA<MoneyParseException>()));
      expect(() => parseMoneyToPaise('1e5'), throwsA(isA<MoneyParseException>()));
      expect(() => parseMoneyToPaise('NaN'), throwsA(isA<MoneyParseException>()));
    });

    test('enforces the maximum amount', () {
      expect(() => parseMoneyToPaise('10000000000.00'), throwsA(isA<MoneyParseException>()));
      expect(parseMoneyToPaise('9999999999.99'), maxMoneyPaise);
    });

    test('computes display percentages with integer arithmetic', () {
      expect(usedPercentTenths(630000, 600000), 1050);
      expect(usedPercentTenths(100000, 0), 0);
      expect(formatPercentTenths(1050), '105.0%');
    });

    test('decimal paise addition remains exact without floating-point drift', () {
      final a = parseMoneyToPaise('0.10');
      final b = parseMoneyToPaise('0.20');
      expect(a + b, 30);
      expect(formatPaise(a + b), '₹0.30');
    });
  });
}
