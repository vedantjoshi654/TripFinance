import 'dart:math';

import '../models.dart';
import 'dates.dart';

/// A single, shared ledger calculation layer.
///
/// Every screen and the PDF renderer use these helpers. All money is integer
/// paise; no double is ever used to calculate a balance.
class LedgerException implements Exception {
  const LedgerException(this.message);
  final String message;
  @override
  String toString() => message;
}

class LedgerSummary {
  const LedgerSummary({
    required this.openingPaise,
    required this.advancesInPeriodPaise,
    required this.givenPaise,
    required this.grossPaise,
    required this.refundsPaise,
    required this.spentPaise,
    required this.remainingPaise,
    required this.expenseCount,
    required this.receiptCount,
    required this.expensesWithReceipts,
  });

  /// Balance carried into the period.
  final int openingPaise;

  /// Advances recorded inside the period.
  final int advancesInPeriodPaise;

  /// Opening + advances in period. For a full tour this equals total advances.
  final int givenPaise;

  final int grossPaise;
  final int refundsPaise;

  /// Gross expenses minus refunds.
  final int spentPaise;

  /// Given minus spent. Equals [closingPaise].
  final int remainingPaise;

  final int expenseCount;
  final int receiptCount;
  final int expensesWithReceipts;

  int get closingPaise => remainingPaise;
  int get missingReceiptCount => expenseCount - expensesWithReceipts;

  /// A visual fraction only. Financial values remain integer paise.
  double get usedFraction {
    if (givenPaise <= 0) return spentPaise > 0 ? 1 : 0;
    return (spentPaise / givenPaise).clamp(0.0, 1.0);
  }

  bool get isOverspent => remainingPaise < 0;
  bool get isBalanced => remainingPaise == 0;

  String get settlementTitle {
    if (remainingPaise < 0) return 'Excess expenses to claim from company';
    if (remainingPaise > 0) return 'Advance balance to return to company';
    return 'No balance';
  }

  String get settlementDetail {
    if (remainingPaise < 0) {
      return 'Spent exceeds the amount given for this period.';
    }
    if (remainingPaise > 0) {
      return 'Unspent advance remains with the employee.';
    }
    return 'Advances and net expenses match exactly.';
  }
}

class DayLedger {
  const DayLedger({
    required this.date,
    required this.openingPaise,
    required this.advancesPaise,
    required this.grossPaise,
    required this.refundsPaise,
    required this.closingPaise,
    required this.expenseCount,
    required this.transactionCount,
  });

  final String date;
  final int openingPaise;
  final int advancesPaise;
  final int grossPaise;
  final int refundsPaise;
  final int closingPaise;
  final int expenseCount;
  final int transactionCount;

  int get spentPaise => grossPaise - refundsPaise;

  bool get hasActivity => transactionCount > 0;
}

class CategoryLedger {
  const CategoryLedger({
    required this.category,
    required this.grossPaise,
    required this.refundsPaise,
    required this.expenseCount,
  });

  final ExpenseCategory category;
  final int grossPaise;
  final int refundsPaise;
  final int expenseCount;

  int get netPaise => grossPaise - refundsPaise;
}

/// Aggregated expense total for a single category on a single calendar day.
class DayCategoryItem {
  const DayCategoryItem({
    required this.category,
    required this.count,
    required this.grossPaise,
    this.descriptions = const <String>[],
  });

  final ExpenseCategory category;
  final int count;
  final int grossPaise;
  final List<String> descriptions;
}

/// Aggregated refund total linked to a category on a single calendar day.
class DayRefundItem {
  const DayRefundItem({
    required this.category,
    required this.count,
    required this.amountPaise,
  });

  final ExpenseCategory category;
  final int count;
  final int amountPaise;
}

/// Simple day-wise expense breakdown showing per-category counts, amounts, and day total.
class DayExpenseBreakdown {
  const DayExpenseBreakdown({
    required this.date,
    required this.items,
    required this.refunds,
    required this.grossPaise,
    required this.refundsPaise,
  });

  final String date;
  final List<DayCategoryItem> items;
  final List<DayRefundItem> refunds;
  final int grossPaise;
  final int refundsPaise;

  int get netPaise => grossPaise - refundsPaise;
  int get itemCount => items.fold<int>(0, (sum, item) => sum + item.count);
}

class LedgerEngine {
  const LedgerEngine._();

  static bool _inRange(String date, String? from, String? to) {
    if (from != null && date.compareTo(from) < 0) return false;
    if (to != null && date.compareTo(to) > 0) return false;
    return true;
  }

  static int _advanceTotal(Tour tour, {String? from, String? to}) => tour.advances
      .where((advance) => _inRange(advance.date, from, to))
      .fold<int>(0, (sum, advance) => sum + advance.amountPaise);

  static int _grossTotal(Tour tour, {String? from, String? to}) => tour.expenses
      .where((expense) => _inRange(expense.date, from, to))
      .fold<int>(0, (sum, expense) => sum + expense.amountPaise);

  static int _refundTotal(Tour tour, {String? from, String? to}) {
    var total = 0;
    for (final expense in tour.expenses) {
      for (final refund in expense.refunds) {
        if (_inRange(refund.date, from, to)) total += refund.amountPaise;
      }
    }
    return total;
  }

  /// Summarises a tour or an inclusive period.
  ///
  /// For a full tour pass no dates: every record is counted, even if a legacy
  /// record happens to sit outside the travel dates. For a period pass [from]
  /// and [to]; the opening balance is every advance minus every net expense
  /// recorded before [from].
  static LedgerSummary summarize(
    Tour tour, {
    String? from,
    String? to,
  }) {
    final periodStart = from;
    final periodEnd = to;

    final opening = periodStart == null
        ? 0
        : _advanceTotal(tour, to: _previousDay(periodStart)) -
              _grossTotal(tour, to: _previousDay(periodStart)) +
              _refundTotal(tour, to: _previousDay(periodStart));

    final advancesInPeriod = _advanceTotal(tour, from: periodStart, to: periodEnd);
    final gross = _grossTotal(tour, from: periodStart, to: periodEnd);
    final refunds = _refundTotal(tour, from: periodStart, to: periodEnd);
    final spent = gross - refunds;
    final given = opening + advancesInPeriod;
    final expenses = tour.expenses
        .where((expense) => _inRange(expense.date, periodStart, periodEnd))
        .toList(growable: false);
    final receiptCount = expenses.fold<int>(
      0,
      (sum, expense) => sum + expense.receipts.length,
    );
    final withReceipts = expenses
        .where((expense) => expense.receipts.isNotEmpty)
        .length;

    return LedgerSummary(
      openingPaise: opening,
      advancesInPeriodPaise: advancesInPeriod,
      givenPaise: given,
      grossPaise: gross,
      refundsPaise: refunds,
      spentPaise: spent,
      remainingPaise: given - spent,
      expenseCount: expenses.length,
      receiptCount: receiptCount,
      expensesWithReceipts: withReceipts,
    );
  }

  static String _previousDay(String iso) {
    final date = parseIsoDate(iso);
    return isoDate(addDays(date, -1));
  }

  static LedgerSummary tourSummary(Tour tour) => summarize(tour);

  /// Day ledgers in chronological order, covering all travel days plus any
  /// pre-tour advances or post-tour refunds/expenses. Days without transactions
  /// inside the travel period are omitted unless [includeEmptyDays] is true.
  static List<DayLedger> days(
    Tour tour, {
    bool includeEmptyDays = false,
  }) {
    var minDate = tour.startDate;
    var maxDate = tour.endDate;
    for (final advance in tour.advances) {
      if (advance.date.compareTo(minDate) < 0) minDate = advance.date;
      if (advance.date.compareTo(maxDate) > 0) maxDate = advance.date;
    }
    for (final expense in tour.expenses) {
      if (expense.date.compareTo(minDate) < 0) minDate = expense.date;
      if (expense.date.compareTo(maxDate) > 0) maxDate = expense.date;
      for (final refund in expense.refunds) {
        if (refund.date.compareTo(minDate) < 0) minDate = refund.date;
        if (refund.date.compareTo(maxDate) > 0) maxDate = refund.date;
      }
    }

    final result = <DayLedger>[];
    var opening = 0;
    for (final date in datesBetween(minDate, maxDate)) {
      final advances = tour.advances
          .where((advance) => advance.date == date)
          .fold<int>(0, (sum, advance) => sum + advance.amountPaise);
      final expenses = tour.expenses
          .where((expense) => expense.date == date)
          .toList(growable: false);
      final gross = expenses.fold<int>(0, (sum, expense) => sum + expense.amountPaise);
      var refunds = 0;
      var refundCount = 0;
      for (final expense in tour.expenses) {
        for (final refund in expense.refunds) {
          if (refund.date == date) {
            refunds += refund.amountPaise;
            refundCount++;
          }
        }
      }
      final advanceCount = tour.advances
          .where((advance) => advance.date == date)
          .length;
      final transactionCount = expenses.length + advanceCount + refundCount;
      final closing = opening + advances - gross + refunds;
      final isTravelDay = isWithin(date, tour.startDate, tour.endDate);
      if (transactionCount > 0 || (includeEmptyDays && isTravelDay)) {
        result.add(
          DayLedger(
            date: date,
            openingPaise: opening,
            advancesPaise: advances,
            grossPaise: gross,
            refundsPaise: refunds,
            closingPaise: closing,
            expenseCount: expenses.length,
            transactionCount: transactionCount,
          ),
        );
      }
      opening = closing;
    }
    return result;
  }

  /// Earliest and latest date across travel dates and all linked transactions.
  static ({String start, String end, bool hasOutsideTransactions}) financialSpan(
    Tour tour,
  ) {
    var start = tour.startDate;
    var end = tour.endDate;
    var outside = false;
    for (final advance in tour.advances) {
      if (!isWithin(advance.date, tour.startDate, tour.endDate)) outside = true;
      if (advance.date.compareTo(start) < 0) start = advance.date;
      if (advance.date.compareTo(end) > 0) end = advance.date;
    }
    for (final expense in tour.expenses) {
      if (!isWithin(expense.date, tour.startDate, tour.endDate)) outside = true;
      if (expense.date.compareTo(start) < 0) start = expense.date;
      if (expense.date.compareTo(end) > 0) end = expense.date;
      for (final refund in expense.refunds) {
        if (!isWithin(refund.date, tour.startDate, tour.endDate)) outside = true;
        if (refund.date.compareTo(start) < 0) start = refund.date;
        if (refund.date.compareTo(end) > 0) end = refund.date;
      }
    }
    return (start: start, end: end, hasOutsideTransactions: outside);
  }

  static DayLedger? day(Tour tour, String date) {
    for (final day in days(tour, includeEmptyDays: true)) {
      if (day.date == date) return day;
    }
    return null;
  }

  static List<CategoryLedger> categories(
    Tour tour, {
    String? from,
    String? to,
  }) {
    final gross = <ExpenseCategory, int>{};
    final refunds = <ExpenseCategory, int>{};
    final counts = <ExpenseCategory, int>{};
    final categoryByExpense = <String, ExpenseCategory>{};
    for (final expense in tour.expenses) {
      categoryByExpense[expense.id] = expense.category;
      if (!_inRange(expense.date, from, to)) continue;
      gross.update(
        expense.category,
        (value) => value + expense.amountPaise,
        ifAbsent: () => expense.amountPaise,
      );
      counts.update(
        expense.category,
        (value) => value + 1,
        ifAbsent: () => 1,
      );
    }
    for (final expense in tour.expenses) {
      for (final refund in expense.refunds) {
        if (!_inRange(refund.date, from, to)) continue;
        final category = categoryByExpense[expense.id] ?? expense.category;
        refunds.update(
          category,
          (value) => value + refund.amountPaise,
          ifAbsent: () => refund.amountPaise,
        );
      }
    }
    final categories = <CategoryLedger>[];
    for (final category in ExpenseCategory.values) {
      final grossPaise = gross[category] ?? 0;
      final refundPaise = refunds[category] ?? 0;
      if (grossPaise == 0 && refundPaise == 0) continue;
      categories.add(
        CategoryLedger(
          category: category,
          grossPaise: grossPaise,
          refundsPaise: refundPaise,
          expenseCount: counts[category] ?? 0,
        ),
      );
    }
    categories.sort((a, b) => b.netPaise.compareTo(a.netPaise));
    return categories;
  }

  static int refundedPaise(Expense expense) => expense.refunds.fold<int>(
    0,
    (sum, refund) => sum + refund.amountPaise,
  );

  static int refundablePaise(Expense expense) =>
      max(0, expense.amountPaise - refundedPaise(expense));

  static void validateRefund(Expense expense, int amountPaise) {
    if (amountPaise <= 0) {
      throw const LedgerException('Refund must be greater than ₹0.00.');
    }
    final refundable = refundablePaise(expense);
    if (amountPaise > refundable) {
      throw LedgerException(
        'Refund cannot exceed the remaining refundable amount.',
      );
    }
  }

  static void validateExpenseEdit(Expense existing, int newAmountPaise) {
    if (newAmountPaise <= 0) {
      throw const LedgerException('Expense must be greater than ₹0.00.');
    }
    final refunded = refundedPaise(existing);
    if (newAmountPaise < refunded) {
      throw LedgerException(
        'Amount cannot be lower than linked refunds. Resolve refunds first.',
      );
    }
  }

  static void validateExpenseDelete(Expense existing) {
    if (existing.refunds.isNotEmpty) {
      throw const LedgerException(
        'Remove linked refunds before deleting this expense.',
      );
    }
  }

  static int activeAdvancePaise(Tour tour) => _advanceTotal(tour);

  static int totalRefundPaise(Tour tour) => _refundTotal(tour);

  /// Lists integrity issues such as expenses outside the tour dates or refunds
  /// dated before their expense. Pre-tour advances and post-tour refunds are valid.
  static List<String> dateIssues(Tour tour) {
    final issues = <String>[];
    if (tour.endDate.compareTo(tour.startDate) < 0) {
      issues.add('The tour end date is before its start date.');
    }
    for (final expense in tour.expenses) {
      if (!isWithin(expense.date, tour.startDate, tour.endDate)) {
        issues.add(
          '${expense.title} on ${formatDateLong(expense.date)} is outside the tour.',
        );
      }
      for (final refund in expense.refunds) {
        if (refund.date.compareTo(expense.date) < 0) {
          issues.add(
            'Refund on ${formatDateLong(refund.date)} is before its expense date.',
          );
        }
      }
    }
    return issues;
  }

  /// Returns chronological per-day expense groups summarized by category,
  /// including entry counts and day totals for simple statements and CSVs.
  static List<DayExpenseBreakdown> dayExpenseBreakdown(
    Tour tour, {
    String? from,
    String? to,
  }) {
    final dates = <String>{};
    for (final expense in tour.expenses) {
      if (_inRange(expense.date, from, to)) {
        dates.add(expense.date);
      }
      for (final refund in expense.refunds) {
        if (_inRange(refund.date, from, to)) {
          dates.add(refund.date);
        }
      }
    }
    final sortedDates = dates.toList()..sort();
    final result = <DayExpenseBreakdown>[];
    for (final date in sortedDates) {
      final expSums = <ExpenseCategory, int>{};
      final expCounts = <ExpenseCategory, int>{};
      final expDescriptions = <ExpenseCategory, List<String>>{};
      final refundSums = <ExpenseCategory, int>{};
      final refundCounts = <ExpenseCategory, int>{};
      var dayGross = 0;
      var dayRefund = 0;

      for (final expense in tour.expenses) {
        if (expense.date == date) {
          dayGross += expense.amountPaise;
          expSums.update(
            expense.category,
            (v) => v + expense.amountPaise,
            ifAbsent: () => expense.amountPaise,
          );
          expCounts.update(
            expense.category,
            (v) => v + 1,
            ifAbsent: () => 1,
          );
          final desc = expense.description.trim();
          if (desc.isNotEmpty) {
            final list = expDescriptions.putIfAbsent(
              expense.category,
              () => <String>[],
            );
            if (!list.contains(desc)) {
              list.add(desc);
            }
          }
        }
        for (final refund in expense.refunds) {
          if (refund.date == date) {
            dayRefund += refund.amountPaise;
            refundSums.update(
              expense.category,
              (v) => v + refund.amountPaise,
              ifAbsent: () => refund.amountPaise,
            );
            refundCounts.update(
              expense.category,
              (v) => v + 1,
              ifAbsent: () => 1,
            );
          }
        }
      }

      final items = <DayCategoryItem>[
        for (final category in ExpenseCategory.values)
          if ((expCounts[category] ?? 0) > 0)
            DayCategoryItem(
              category: category,
              count: expCounts[category]!,
              grossPaise: expSums[category]!,
              descriptions: List<String>.unmodifiable(
                expDescriptions[category] ?? const <String>[],
              ),
            ),
      ];
      final refunds = <DayRefundItem>[
        for (final category in ExpenseCategory.values)
          if ((refundCounts[category] ?? 0) > 0)
            DayRefundItem(
              category: category,
              count: refundCounts[category]!,
              amountPaise: refundSums[category]!,
            ),
      ];

      result.add(
        DayExpenseBreakdown(
          date: date,
          items: items,
          refunds: refunds,
          grossPaise: dayGross,
          refundsPaise: dayRefund,
        ),
      );
    }
    return result;
  }
}
