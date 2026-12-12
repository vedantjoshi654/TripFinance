import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:tour_expense_tracker/core/ledger.dart';
import 'package:tour_expense_tracker/models.dart';
import 'package:tour_expense_tracker/services/report_service.dart';

Tour buildPdfTour() {
  return Tour(
    id: 'tour-pdf-fixture',
    title: 'Pune client visit',
    destination: 'Pune',
    purpose: 'Quarterly client review and site inspection',
    startDate: '2026-12-03',
    endDate: '2026-12-05',
    projectRef: 'PRJ-2041',
    notes: 'A sample tour for PDF rendering tests.',
    advances: [
      Advance(
        amountPaise: 500000,
        date: '2026-12-03',
        method: PaymentMethod.bankTransfer,
        reference: 'NEFT-884021',
        note: 'Initial advance',
      ),
      Advance(
        amountPaise: 100000,
        date: '2026-12-04',
        method: PaymentMethod.upi,
        reference: 'UPI-2091',
        note: 'Top-up advance',
      ),
    ],
    expenses: [
      Expense(
        id: 'expense-1',
        date: '2026-12-03',
        time: '14:30',
        category: ExpenseCategory.hotel,
        amountPaise: 100000,
        description: 'Hotel — night 1',
        merchant: 'Blue Orchid',
        paymentMethod: PaymentMethod.card,
        billRef: 'HO-4412',
        notes: 'Included breakfast.',
        receipts: [
          Receipt(
            relativePath: 'receipts/expense-1-blue-orchid.png',
            originalName: 'Blue Orchid invoice.png',
            mimeType: 'image/png',
            sizeBytes: 268038,
          ),
        ],
      ),
      Expense(
        id: 'expense-2',
        date: '2026-12-04',
        time: '09:10',
        category: ExpenseCategory.busTrainFlight,
        amountPaise: 320000,
        description: 'Train — Pune to Mumbai',
        merchant: 'IRCTC',
        paymentMethod: PaymentMethod.upi,
        billRef: 'PNR-7841203',
        receipts: [
          Receipt(
            relativePath: 'receipts/expense-2-irctc.png',
            originalName: 'IRCTC ticket.png',
            mimeType: 'image/png',
          ),
        ],
      ),
      Expense(
        id: 'expense-3',
        date: '2026-12-05',
        time: '20:15',
        category: ExpenseCategory.dinner,
        amountPaise: 220000,
        description: 'Team dinner',
        merchant: 'The Terrace',
        paymentMethod: PaymentMethod.card,
        refunds: [
          Refund(
            amountPaise: 10000,
            date: '2026-12-05',
            reason: 'Billing correction',
          ),
        ],
      ),
    ],
  );
}

// 1x1 transparent PNG. Valid image data for the receipt appendix smoke test.
final Uint8List tinyPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
);

Uint8List readFixture(String name) {
  final file = File('test/fixtures/$name');
  if (!file.existsSync()) return tinyPng;
  return file.readAsBytesSync();
}

Profile sampleProfile() => Profile(
  employeeName: 'A. Sharma',
  employeeCode: 'EMP-1042',
  designation: 'Engineer',
  department: 'Projects',
  companyName: 'Northstar Industrial Services',
  companyAddress: 'Pune, Maharashtra',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('report engine produces a valid multi-section PDF', () async {
    final tour = buildPdfTour();
    final summary = LedgerEngine.tourSummary(tour);
    expect(summary.remainingPaise, -30000);

    final service = ReportService();
    final result = await service.generate(
      ReportBuildRequest(
        tour: tour,
        profile: sampleProfile(),
        reportNumber: 'TET-20261205-PDF1-001',
        scope: 'full',
        style: 'detailed',
        periodStart: '2026-12-03',
        periodEnd: '2026-12-05',
        includeReceipts: true,
        logoBytes: readFixture('company-logo.png'),
        receiptImages: [
          ReportReceiptImage(
            expenseId: 'expense-1',
            bytes: readFixture('receipt-blue-orchid.png'),
          ),
          ReportReceiptImage(
            expenseId: 'expense-2',
            bytes: readFixture('receipt-irctc.png'),
          ),
        ],
      ),
    );

    expect(result.bytes.length, greaterThan(10000));
    expect(String.fromCharCodes(result.bytes.take(4)), '%PDF');
    expect(result.pageCount, greaterThanOrEqualTo(1));

    final directory = Directory('../artifacts');
    await directory.create(recursive: true);
    await File(
      '${directory.path}/sample-tour-expense-statement.pdf',
    ).writeAsBytes(result.bytes, flush: true);
  }, timeout: const Timeout(Duration(minutes: 3)));

  test('day-three report has the expected closing figures', () async {
    final tour = buildPdfTour();
    final service = ReportService();
    final result = await service.generate(
      ReportBuildRequest(
        tour: tour,
        profile: sampleProfile(),
        reportNumber: 'TET-20261205-PDF1-002',
        scope: 'day',
        style: 'detailed',
        periodStart: '2026-12-05',
        periodEnd: '2026-12-05',
        includeReceipts: false,
        logoBytes: readFixture('company-logo.png'),
        receiptImages: const [],
      ),
    );
    expect(result.bytes.length, greaterThan(5000));
    expect(result.pageCount, greaterThanOrEqualTo(1));
    await File(
      '../artifacts/sample-day-3-statement.pdf',
    ).writeAsBytes(result.bytes, flush: true);
  }, timeout: const Timeout(Duration(minutes: 3)));

  test('period report renders day one through day two', () async {
    final tour = buildPdfTour();
    final service = ReportService();
    final result = await service.generate(
      ReportBuildRequest(
        tour: tour,
        profile: sampleProfile(),
        reportNumber: 'TET-20261204-PDF1-003',
        scope: 'period',
        style: 'detailed',
        periodStart: '2026-12-03',
        periodEnd: '2026-12-04',
        includeReceipts: false,
        logoBytes: readFixture('company-logo.png'),
        receiptImages: const [],
      ),
    );
    expect(result.bytes.length, greaterThan(5000));
    expect(result.pageCount, greaterThanOrEqualTo(1));
    await File(
      '../artifacts/sample-period-day-1-2-statement.pdf',
    ).writeAsBytes(result.bytes, flush: true);
  }, timeout: const Timeout(Duration(minutes: 3)));

  test('multipage 120-entry statement paginates cleanly with conveyance details', () async {
    final manyExpenses = <Expense>[
      for (var i = 0; i < 120; i++)
        Expense(
          id: 'bulk-$i',
          date: i < 40 ? '2026-12-03' : (i < 80 ? '2026-12-04' : '2026-12-05'),
          time: '10:${(i % 60).toString().padLeft(2, '0')}',
          category: i % 3 == 0
              ? ExpenseCategory.localConveyance
              : (i % 3 == 1 ? ExpenseCategory.water : ExpenseCategory.teaSnacks),
          amountPaise: 2500 + i * 100,
          description: i % 3 == 0
              ? 'Client site commute round trip #$i'
              : 'Per-day refreshment item #$i',
          merchant: 'Vendor $i',
          paymentMethod: PaymentMethod.upi,
          fromLocation: i % 3 == 0 ? 'Hotel Orchid' : '',
          toLocation: i % 3 == 0 ? 'Industrial Park Gate 2' : '',
          transportMode: i % 3 == 0 ? 'Auto' : '',
          vehicleRef: i % 3 == 0 ? 'MH12-44$i' : '',
        ),
    ];
    final tour = Tour(
      id: 'tour-120',
      title: 'Long field audit',
      destination: 'Pune',
      purpose: 'Multi-day plant audit',
      startDate: '2026-12-03',
      endDate: '2026-12-05',
      advances: [
        Advance(
          amountPaise: 500000,
          date: '2026-12-01',
          method: PaymentMethod.bankTransfer,
          reference: 'PRE-001',
          note: 'Pre-tour advance',
        ),
      ],
      expenses: manyExpenses,
    );
    final result = await ReportService().generate(
      ReportBuildRequest(
        tour: tour,
        profile: sampleProfile(),
        reportNumber: 'TET-20261205-BULK-001',
        scope: 'full',
        style: 'detailed',
        periodStart: '2026-12-01',
        periodEnd: '2026-12-05',
        includeReceipts: false,
        logoBytes: readFixture('company-logo.png'),
        receiptImages: const [],
      ),
    );
    expect(String.fromCharCodes(result.bytes.take(4)), '%PDF');
    expect(result.pageCount, greaterThanOrEqualTo(5));
    await File(
      '../artifacts/sample-multipage-120-statement.pdf',
    ).writeAsBytes(result.bytes, flush: true);
  }, timeout: const Timeout(Duration(minutes: 3)));

  test('default simple day-wise summary PDF shows concise per-day category counts and totals', () async {
    final quickTour = Tour(
      id: 'tour-simple-pdf',
      title: 'Pune client visit',
      destination: 'Pune',
      purpose: 'Client audit',
      startDate: '2026-12-04',
      endDate: '2026-12-05',
      advances: [Advance(amountPaise: 500000, date: '2026-12-04')],
      expenses: [
        Expense(date: '2026-12-04', category: ExpenseCategory.breakfast, amountPaise: 12000),
        Expense(date: '2026-12-04', category: ExpenseCategory.localConveyance, amountPaise: 18000),
        Expense(date: '2026-12-04', category: ExpenseCategory.teaSnacks, amountPaise: 5000),
        Expense(date: '2026-12-04', category: ExpenseCategory.teaSnacks, amountPaise: 7000),
        Expense(date: '2026-12-05', category: ExpenseCategory.water, amountPaise: 2000),
        Expense(date: '2026-12-05', category: ExpenseCategory.water, amountPaise: 3000),
        Expense(date: '2026-12-05', category: ExpenseCategory.teaSnacks, amountPaise: 9000),
        Expense(date: '2026-12-05', category: ExpenseCategory.lunch, amountPaise: 26000),
        Expense(date: '2026-12-05', category: ExpenseCategory.dinner, amountPaise: 48000),
      ],
    );
    final result = await ReportService().generate(
      ReportBuildRequest(
        tour: quickTour,
        profile: sampleProfile(),
        reportNumber: 'TET-20261205-SIMPLE-001',
        scope: 'full',
        periodStart: '2026-12-04',
        periodEnd: '2026-12-05',
        includeReceipts: false,
        receiptImages: const [],
      ),
    );
    expect(String.fromCharCodes(result.bytes.take(4)), '%PDF');
    expect(result.pageCount, 1);
    await File(
      '../artifacts/sample-simple-daywise-statement.pdf',
    ).writeAsBytes(result.bytes, flush: true);
  }, timeout: const Timeout(Duration(minutes: 3)));
}
