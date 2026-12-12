import 'package:flutter_test/flutter_test.dart';
import 'package:tour_expense_tracker/core/ledger.dart';
import 'package:tour_expense_tracker/models.dart';

Tour acceptanceFixture() {
  final dayOne = Expense(
    id: 'exp-hotel-1',
    date: '2026-12-03',
    time: '14:30',
    category: ExpenseCategory.hotel,
    amountPaise: 100000,
    description: 'Hotel — night 1',
    paymentMethod: PaymentMethod.card,
  );
  final dayTwo = Expense(
    id: 'exp-travel-2',
    date: '2026-12-04',
    time: '09:10',
    category: ExpenseCategory.busTrainFlight,
    amountPaise: 320000,
    description: 'Train — Pune to Mumbai',
    paymentMethod: PaymentMethod.upi,
  );
  final dayThree = Expense(
    id: 'exp-dinner-3',
    date: '2026-12-05',
    time: '20:15',
    category: ExpenseCategory.dinner,
    amountPaise: 220000,
    description: 'Team dinner',
    paymentMethod: PaymentMethod.card,
    refunds: [
      Refund(
        id: 'refund-3',
        amountPaise: 10000,
        date: '2026-12-05',
        reason: 'Billing correction',
      ),
    ],
  );

  return Tour(
    id: 'tour-fixture',
    title: 'Client visit',
    destination: 'Pune',
    purpose: 'Quarterly review',
    startDate: '2026-12-03',
    endDate: '2026-12-05',
    advances: [
      Advance(
        id: 'advance-1',
        amountPaise: 500000,
        date: '2026-12-03',
        method: PaymentMethod.bankTransfer,
      ),
      Advance(
        id: 'advance-2',
        amountPaise: 100000,
        date: '2026-12-04',
        method: PaymentMethod.upi,
      ),
    ],
    expenses: [dayOne, dayTwo, dayThree],
  );
}

void main() {
  group('Acceptance fixture', () {
    test('full tour totals match the required statement', () {
      final summary = LedgerEngine.tourSummary(acceptanceFixture());
      expect(summary.givenPaise, 600000);
      expect(summary.grossPaise, 640000);
      expect(summary.refundsPaise, 10000);
      expect(summary.spentPaise, 630000);
      expect(summary.remainingPaise, -30000);
      expect(summary.closingPaise, -30000);
      expect(summary.openingPaise, 0);
      expect(summary.settlementTitle, 'Excess expenses to claim from company');
    });

    test('day-wise opening and closing balances are exact', () {
      final days = LedgerEngine.days(acceptanceFixture());
      expect(days, hasLength(3));

      expect(days[0].date, '2026-12-03');
      expect(days[0].openingPaise, 0);
      expect(days[0].advancesPaise, 500000);
      expect(days[0].grossPaise, 100000);
      expect(days[0].closingPaise, 400000);

      expect(days[1].date, '2026-12-04');
      expect(days[1].openingPaise, 400000);
      expect(days[1].advancesPaise, 100000);
      expect(days[1].grossPaise, 320000);
      expect(days[1].closingPaise, 180000);

      expect(days[2].date, '2026-12-05');
      expect(days[2].openingPaise, 180000);
      expect(days[2].refundsPaise, 10000);
      expect(days[2].spentPaise, 210000);
      expect(days[2].closingPaise, -30000);
    });

    test('day-three statement opens at 1,800 and closes at -300', () {
      final summary = LedgerEngine.summarize(
        acceptanceFixture(),
        from: '2026-12-05',
        to: '2026-12-05',
      );
      expect(summary.openingPaise, 180000);
      expect(summary.advancesInPeriodPaise, 0);
      expect(summary.givenPaise, 180000);
      expect(summary.grossPaise, 220000);
      expect(summary.refundsPaise, 10000);
      expect(summary.spentPaise, 210000);
      expect(summary.remainingPaise, -30000);
      expect(summary.closingPaise, -30000);
    });

    test('category totals reconcile to net spend', () {
      final categories = LedgerEngine.categories(acceptanceFixture());
      final net = categories.fold<int>(0, (sum, item) => sum + item.netPaise);
      expect(net, 630000);
      expect(categories.first.category, ExpenseCategory.busTrainFlight);
      expect(categories.first.netPaise, 320000);
      final hotel = categories.firstWhere(
        (item) => item.category == ExpenseCategory.hotel,
      );
      expect(hotel.grossPaise, 100000);
      expect(hotel.refundsPaise, 0);
      final dinner = categories.firstWhere(
        (item) => item.category == ExpenseCategory.dinner,
      );
      expect(dinner.grossPaise, 220000);
      expect(dinner.refundsPaise, 10000);
      expect(dinner.netPaise, 210000);
    });

    test('empty category returns an empty list', () {
      final tour = acceptanceFixture()..expenses.clear();
      expect(LedgerEngine.categories(tour), isEmpty);
    });

    test('progress is visual-only and clamped', () {
      final summary = LedgerEngine.tourSummary(acceptanceFixture());
      expect(summary.usedFraction, closeTo(1.0, 0.000001));
      expect(summary.isOverspent, isTrue);
    });
  });

  group('Refund integrity', () {
    test('caps refunds at the remaining refundable amount', () {
      final tour = acceptanceFixture();
      final expense = tour.expenses.last;
      expect(LedgerEngine.refundedPaise(expense), 10000);
      expect(LedgerEngine.refundablePaise(expense), 210000);
      LedgerEngine.validateRefund(expense, 210000);
      expect(
        () => LedgerEngine.validateRefund(expense, 210001),
        throwsA(isA<LedgerException>()),
      );
      expect(
        () => LedgerEngine.validateRefund(expense, 0),
        throwsA(isA<LedgerException>()),
      );
    });
  });

  group('Period and edge cases', () {
    test('zero advances with zero expenses has no balance', () {
      final tour = acceptanceFixture()
        ..advances.clear()
        ..expenses.clear();
      final summary = LedgerEngine.tourSummary(tour);
      expect(summary.givenPaise, 0);
      expect(summary.spentPaise, 0);
      expect(summary.remainingPaise, 0);
      expect(summary.settlementTitle, 'No balance');
    });

    test('period opening includes earlier advances and expenses', () {
      final summary = LedgerEngine.summarize(
        acceptanceFixture(),
        from: '2026-12-04',
        to: '2026-12-04',
      );
      expect(summary.openingPaise, 400000);
      expect(summary.givenPaise, 500000);
      expect(summary.spentPaise, 320000);
      expect(summary.remainingPaise, 180000);
    });

    test('refunds dated later reduce the original category in that period', () {
      final tour = acceptanceFixture();
      final refund = tour.expenses.last.refunds.first;
      refund.date = '2026-12-06';
      final categories = LedgerEngine.categories(
        tour,
        from: '2026-12-06',
        to: '2026-12-06',
      );
      expect(categories, hasLength(1));
      expect(categories.first.category, ExpenseCategory.dinner);
      expect(categories.first.grossPaise, 0);
      expect(categories.first.refundsPaise, 10000);
      expect(categories.first.netPaise, -10000);
    });

    test('date issues are reported after a bad import', () {
      final tour = acceptanceFixture();
      tour.expenses.first.date = '2026-12-09';
      final issues = LedgerEngine.dateIssues(tour);
      expect(issues, isNotEmpty);
      expect(issues.first, contains('outside the tour'));
    });

    test('JSON round trip preserves all ledger values', () {
      final original = acceptanceFixture();
      final copy = Tour.fromJson(original.toJson());
      final a = LedgerEngine.tourSummary(original);
      final b = LedgerEngine.tourSummary(copy);
      expect(b.givenPaise, a.givenPaise);
      expect(b.grossPaise, a.grossPaise);
      expect(b.refundsPaise, a.refundsPaise);
      expect(b.spentPaise, a.spentPaise);
      expect(b.remainingPaise, a.remainingPaise);
      expect(copy.expenses.last.refunds.single.reason, 'Billing correction');
    });

    test('pre-tour advances, cross-day refunds and post-tour refunds reconcile in days()', () {
      final hotel = Expense(
        id: 'h1',
        date: '2026-12-03',
        category: ExpenseCategory.hotel,
        amountPaise: 200000,
        refunds: [
          Refund(
            id: 'r1',
            amountPaise: 50000,
            date: '2026-12-05',
            reason: 'Late refund on Day 3',
          ),
          Refund(
            id: 'r2',
            amountPaise: 25000,
            date: '2026-12-07',
            reason: 'Post-tour adjustment',
          ),
        ],
      );
      final tour = Tour(
        id: 't-cross',
        title: 'Cross date test',
        destination: 'Mumbai',
        purpose: 'Audit',
        startDate: '2026-12-03',
        endDate: '2026-12-05',
        advances: [
          Advance(amountPaise: 500000, date: '2026-12-01', note: 'Pre-tour'),
        ],
        expenses: [hotel],
      );

      final summary = LedgerEngine.tourSummary(tour);
      expect(summary.givenPaise, 500000);
      expect(summary.grossPaise, 200000);
      expect(summary.refundsPaise, 75000);
      expect(summary.spentPaise, 125000);
      expect(summary.remainingPaise, 375000);

      final days = LedgerEngine.days(tour);
      expect(days.map((d) => d.date).toList(), [
        '2026-12-01',
        '2026-12-03',
        '2026-12-05',
        '2026-12-07',
      ]);
      expect(days.first.advancesPaise, 500000);
      expect(days.first.closingPaise, 500000);
      expect(days[1].openingPaise, 500000);
      expect(days[1].closingPaise, 300000);
      expect(days[2].refundsPaise, 50000);
      expect(days[2].closingPaise, 350000);
      expect(days.last.refundsPaise, 25000);
      expect(days.last.closingPaise, summary.remainingPaise);
      expect(LedgerEngine.dateIssues(tour), isEmpty);
    });

    test('expense edit/delete guards enforce resolving linked refunds first', () {
      final tour = acceptanceFixture();
      final dinner = tour.expenses.last; // 220000 with 10000 refunded
      expect(
        () => LedgerEngine.validateExpenseEdit(dinner, 5000),
        throwsA(isA<LedgerException>()),
      );
      LedgerEngine.validateExpenseEdit(dinner, 10000);
      expect(
        () => LedgerEngine.validateExpenseDelete(dinner),
        throwsA(isA<LedgerException>()),
      );
      dinner.refunds.clear();
      LedgerEngine.validateExpenseDelete(dinner);
    });

    test('dayExpenseBreakdown groups per-day categories with counts and day totals', () {
      final tour = Tour(
        id: 't-simple',
        title: 'Quick travel',
        destination: 'Pune',
        purpose: 'Audit',
        startDate: '2026-12-04',
        endDate: '2026-12-05',
        advances: [Advance(amountPaise: 500000, date: '2026-12-04')],
        expenses: [
          Expense(date: '2026-12-04', category: ExpenseCategory.water, amountPaise: 2000),
          Expense(date: '2026-12-04', category: ExpenseCategory.water, amountPaise: 3000),
          Expense(date: '2026-12-04', category: ExpenseCategory.teaSnacks, amountPaise: 8000),
          Expense(
            date: '2026-12-05',
            category: ExpenseCategory.dinner,
            amountPaise: 45000,
            refunds: [Refund(amountPaise: 5000, date: '2026-12-05', reason: 'Discount')],
          ),
          Expense(date: '2026-12-05', category: ExpenseCategory.teaSnacks, amountPaise: 5000),
          Expense(date: '2026-12-05', category: ExpenseCategory.teaSnacks, amountPaise: 7000),
        ],
      );

      final days = LedgerEngine.dayExpenseBreakdown(tour);
      expect(days.length, 2);
      expect(days[0].date, '2026-12-04');
      expect(days[0].itemCount, 3);
      expect(days[0].netPaise, 13000);
      expect(days[0].items.map((e) => '${e.category.code}:${e.count}:${e.grossPaise}').toList(), [
        'tea_snacks:1:8000',
        'water:2:5000',
      ]);

      expect(days[1].date, '2026-12-05');
      expect(days[1].itemCount, 3);
      expect(days[1].grossPaise, 57000);
      expect(days[1].refundsPaise, 5000);
      expect(days[1].netPaise, 52000);
      expect(days[1].items.map((e) => '${e.category.code}:${e.count}:${e.grossPaise}').toList(), [
        'dinner:1:45000',
        'tea_snacks:2:12000',
      ]);
      expect(days[1].refunds.single.amountPaise, 5000);
    });
  });
}
