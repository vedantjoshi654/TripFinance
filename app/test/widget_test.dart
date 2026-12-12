import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tour_expense_tracker/core/ledger.dart';
import 'package:tour_expense_tracker/theme/app_theme.dart';
import 'package:tour_expense_tracker/ui/widgets/financial.dart';

void main() {
  testWidgets('KPI trio keeps the required order and formats Indian rupees', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(Brightness.light),
        home: const Scaffold(
          body: Padding(
            padding: EdgeInsets.all(16),
            child: KpiTrio(
              summary: LedgerSummary(
                openingPaise: 0,
                advancesInPeriodPaise: 600000,
                givenPaise: 600000,
                grossPaise: 640000,
                refundsPaise: 10000,
                spentPaise: 630000,
                remainingPaise: -30000,
                expenseCount: 3,
                receiptCount: 0,
                expensesWithReceipts: 0,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Given Amount'), findsOneWidget);
    expect(find.text('Remaining Amount'), findsOneWidget);
    expect(find.text('Spent Amount'), findsOneWidget);
    expect(find.text('₹6,000.00'), findsOneWidget);
    expect(find.text('-₹300.00'), findsOneWidget);
    expect(find.text('₹6,300.00'), findsOneWidget);
    expect(find.textContaining('Extra spent'), findsOneWidget);

    final given = tester.getTopLeft(find.text('Given Amount'));
    final remaining = tester.getTopLeft(find.text('Remaining Amount'));
    final spent = tester.getTopLeft(find.text('Spent Amount'));
    final ordered = given.dy < remaining.dy
        ? given.dy < spent.dy && remaining.dy < spent.dy
        : given.dy == remaining.dy &&
              remaining.dy == spent.dy &&
              given.dx < remaining.dx &&
              remaining.dx < spent.dx;
    expect(ordered, isTrue);
  });

  testWidgets('KPI trio reflows vertically at narrow 320dp width and large text without clipping', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.8)),
        child: MaterialApp(
          theme: AppTheme.build(Brightness.light),
          home: const Scaffold(
            body: SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: KpiTrio(
                summary: LedgerSummary(
                  openingPaise: 0,
                  advancesInPeriodPaise: 12345678,
                  givenPaise: 12345678,
                  grossPaise: 12345678,
                  refundsPaise: 0,
                  spentPaise: 12345678,
                  remainingPaise: 0,
                  expenseCount: 1,
                  receiptCount: 0,
                  expensesWithReceipts: 0,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('₹1,23,456.78'), findsNWidgets(2));
    expect(find.text('₹0.00'), findsOneWidget);
    final given = tester.getTopLeft(find.text('Given Amount'));
    final remaining = tester.getTopLeft(find.text('Remaining Amount'));
    final spent = tester.getTopLeft(find.text('Spent Amount'));
    expect(given.dy < remaining.dy, isTrue);
    expect(remaining.dy < spent.dy, isTrue);
  });
}
