import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tour_expense_tracker/app_scope.dart';
import 'package:tour_expense_tracker/core/ledger.dart';
import 'package:tour_expense_tracker/data/app_repository.dart';
import 'package:tour_expense_tracker/models.dart';
import 'package:tour_expense_tracker/services/backup_service.dart';
import 'package:tour_expense_tracker/services/receipt_service.dart';
import 'package:tour_expense_tracker/services/report_service.dart';
import 'package:tour_expense_tracker/state/app_controller.dart';
import 'package:tour_expense_tracker/theme/app_theme.dart';
import 'package:tour_expense_tracker/ui/screens/reports_screen.dart';
import 'package:tour_expense_tracker/ui/screens/tour_form_screen.dart';
import 'package:tour_expense_tracker/ui/widgets/common.dart';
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

  testWidgets('ModernSwitch renders cleanly without Material ancestor error', (
    tester,
  ) async {
    bool value = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(Brightness.dark),
        home: StatefulBuilder(
          builder: (context, setState) {
            return Center(
              child: SoftCard(
                child: ModernSwitch(
                  value: value,
                  onChanged: (next) => setState(() => value = next),
                ),
              ),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(value, isTrue);
  });

  testWidgets('TourFormScreen extends end date with +1, +3, +7 day chips', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(Brightness.dark),
        home: const TourFormScreen(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.dragUntilVisible(
      find.text('+3 days'),
      find.byType(ListView),
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();
    expect(find.text('3 days'), findsOneWidget);
    await tester.tap(find.text('+3 days'));
    await tester.pumpAndSettle();
    expect(find.text('6 days'), findsOneWidget);
  });

  testWidgets('ReportsScreen shows Attached receipts and opens viewer on View tap', (
    tester,
  ) async {
    final tempDir = Directory.systemTemp.createTempSync('trip_finance_test_');
    addTearDown(() => tempDir.deleteSync(recursive: true));

    final repo = AppRepository(tempDir);
    final tour = Tour(
      id: 't1',
      title: 'Mumbai Visit',
      destination: 'Mumbai',
      purpose: 'Client work',
      startDate: '2026-12-11',
      endDate: '2026-12-13',
      expenses: [
        Expense(
          id: 'e1',
          date: '2026-12-11',
          category: ExpenseCategory.dinner,
          amountPaise: 45000,
          description: 'Client Dinner',
          receipts: [
            Receipt(
              id: 'r1',
              relativePath: 'receipts/dinner.jpg',
            ),
          ],
        ),
      ],
    );
    final controller = AppController(
      repository: repo,
      receipts: ReceiptService(repo),
      backupService: BackupService(repo),
      reportService: ReportService(),
    )..data = AppData(tours: [tour]);

    await tester.pumpWidget(
      AppScope(
        controller: controller,
        child: MaterialApp(
          theme: AppTheme.build(Brightness.dark),
          home: const Scaffold(body: ReportsScreen()),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Attached receipts'), findsOneWidget);
    expect(find.text('Client Dinner'), findsOneWidget);
    expect(find.text('View'), findsOneWidget);

    await tester.tap(find.text('View'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Pinch to zoom · stored on this device'), findsOneWidget);
  });
}
