import 'dart:isolate';

import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../core/dates.dart';
import '../core/ledger.dart';
import '../core/money.dart';
import '../models.dart';

class ReportException implements Exception {
  const ReportException(this.message);
  final String message;
  @override
  String toString() => message;
}

class ReportReceiptImage {
  const ReportReceiptImage({required this.expenseId, required this.bytes});
  final String expenseId;
  final Uint8List bytes;
}

class ReportBuildRequest {
  const ReportBuildRequest({
    required this.tour,
    required this.profile,
    required this.reportNumber,
    required this.scope,
    this.style = 'simple',
    required this.periodStart,
    required this.periodEnd,
    required this.includeReceipts,
    required this.receiptImages,
    this.logoBytes,
    this.appVersion = '1.0.0',
  });

  final Tour tour;
  final Profile profile;
  final String reportNumber;
  final String scope;
  final String style;
  final String periodStart;
  final String periodEnd;
  final bool includeReceipts;
  final List<ReportReceiptImage> receiptImages;
  final Uint8List? logoBytes;
  final String appVersion;
}

class ReportBuildResult {
  const ReportBuildResult({required this.bytes, required this.pageCount});
  final Uint8List bytes;
  final int pageCount;
}

class ReportService {
  static const _fontAssets = {
    'regular': 'assets/fonts/Inter-Regular.ttf',
    'medium': 'assets/fonts/Inter-Medium.ttf',
    'semibold': 'assets/fonts/Inter-SemiBold.ttf',
    'bold': 'assets/fonts/Inter-Bold.ttf',
    'extrabold': 'assets/fonts/Inter-ExtraBold.ttf',
    'display': 'assets/fonts/InterDisplay-Bold.ttf',
  };

  Future<Map<String, Uint8List>> loadFonts() async {
    final result = <String, Uint8List>{};
    for (final entry in _fontAssets.entries) {
      final data = await rootBundle.load(entry.value);
      result[entry.key] = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
    }
    return result;
  }

  Future<ReportBuildResult> generate(ReportBuildRequest request) async {
    try {
      final fonts = await loadFonts();
      final payload = <String, dynamic>{
        'tour': request.tour.toJson(),
        'profile': request.profile.toJson(),
        'reportNumber': request.reportNumber,
        'scope': request.scope,
        'style': request.style,
        'periodStart': request.periodStart,
        'periodEnd': request.periodEnd,
        'includeReceipts': request.includeReceipts,
        'generatedAt': DateTime.now().toIso8601String(),
        'appVersion': request.appVersion,
        'logo': request.logoBytes,
        'fonts': fonts,
        'receipts': [
          for (final image in request.receiptImages)
            {'expenseId': image.expenseId, 'bytes': image.bytes},
        ],
      };
      final result = await Isolate.run(
        () => _buildInIsolate(payload),
        debugName: 'tour-expense-pdf',
      );
      if (result.bytes.isEmpty) {
        throw const ReportException('The PDF came back empty. Please try again.');
      }
      return result;
    } on ReportException {
      rethrow;
    } catch (error) {
      throw ReportException('Could not build the PDF: $error');
    }
  }
}

Future<ReportBuildResult> _buildInIsolate(Map<String, dynamic> payload) async {
  final tour = Tour.fromJson(payload['tour'] as Map<String, dynamic>);
  final profile = Profile.fromJson(payload['profile'] as Map<String, dynamic>);
  final fontBytes = <String, Uint8List>{};
  (payload['fonts'] as Map<String, dynamic>).forEach((key, value) {
    if (value is Uint8List) fontBytes[key] = value;
  });
  final receipts = <String, List<Uint8List>>{};
  for (final raw in (payload['receipts'] as List<dynamic>)) {
    if (raw is! Map) continue;
    final expenseId = '${raw['expenseId']}';
    final bytes = raw['bytes'];
    if (bytes is Uint8List) {
      receipts.putIfAbsent(expenseId, () => []).add(bytes);
    }
  }
  final logo = payload['logo'];
  final builder = _ReportDocument(
    tour: tour,
    profile: profile,
    reportNumber: '${payload['reportNumber']}',
    scope: '${payload['scope']}',
    style: '${payload['style'] ?? 'simple'}',
    periodStart: '${payload['periodStart']}',
    periodEnd: '${payload['periodEnd']}',
    includeReceipts: payload['includeReceipts'] == true,
    generatedAt:
        DateTime.tryParse('${payload['generatedAt']}') ?? DateTime.now(),
    appVersion: '${payload['appVersion']}',
    fonts: fontBytes,
    receiptImages: receipts,
    logoBytes: logo is Uint8List ? logo : null,
  );

  final first = await builder.render(totalPages: null);
  final finalPass = await builder.render(totalPages: first.pageCount);
  return ReportBuildResult(
    bytes: finalPass.bytes,
    pageCount: finalPass.pageCount,
  );
}

class _RenderedReport {
  const _RenderedReport({required this.bytes, required this.pageCount});
  final Uint8List bytes;
  final int pageCount;
}

class _ReportDocument {
  _ReportDocument({
    required this.tour,
    required this.profile,
    required this.reportNumber,
    required this.scope,
    required this.style,
    required this.periodStart,
    required this.periodEnd,
    required this.includeReceipts,
    required this.generatedAt,
    required this.appVersion,
    required this.fonts,
    required this.receiptImages,
    required this.logoBytes,
  });

  final Tour tour;
  final Profile profile;
  final String reportNumber;
  final String scope;
  final String style;
  final String periodStart;
  final String periodEnd;
  final bool includeReceipts;
  final DateTime generatedAt;
  final String appVersion;
  final Map<String, Uint8List> fonts;
  final Map<String, List<Uint8List>> receiptImages;
  final Uint8List? logoBytes;

  static final PdfColor _navy = PdfColor.fromInt(0xFF10283F);
  static final PdfColor _deep = PdfColor.fromInt(0xFF0B4F8A);
  static final PdfColor _blue = PdfColor.fromInt(0xFF2688F5);
  static final PdfColor _sky = PdfColor.fromInt(0xFFEAF4FF);
  static final PdfColor _mist = PdfColor.fromInt(0xFFF5F8FC);
  static final PdfColor _line = PdfColor.fromInt(0xFFDDE8F3);
  static final PdfColor _ink = PdfColor.fromInt(0xFF122033);
  static final PdfColor _muted = PdfColor.fromInt(0xFF617388);
  static final PdfColor _mint = PdfColor.fromInt(0xFF118A68);
  static final PdfColor _mintSoft = PdfColor.fromInt(0xFFE8F7F1);
  static final PdfColor _red = PdfColor.fromInt(0xFFB42318);
  static final PdfColor _redSoft = PdfColor.fromInt(0xFFFDECEA);
  static final PdfColor _amber = PdfColor.fromInt(0xFFB26A00);
  static final PdfColor _amberSoft = PdfColor.fromInt(0xFFFFF5E3);

  late final LedgerSummary summary = scope == 'full'
      ? LedgerEngine.tourSummary(tour)
      : LedgerEngine.summarize(
          tour,
          from: periodStart,
          to: periodEnd,
        );
  late final List<DayLedger> days = _periodDays();
  late final List<CategoryLedger> categories = scope == 'full'
      ? LedgerEngine.categories(tour)
      : LedgerEngine.categories(
          tour,
          from: periodStart,
          to: periodEnd,
        );
  late final List<Expense> expenses = _periodExpenses();
  late final List<Advance> advances = _periodAdvances();
  late final List<({Expense expense, Refund refund})> refunds = _periodRefunds();

  late final pw.Font _regular = _font('regular');
  late final pw.Font _medium = _font('medium');
  late final pw.Font _semibold = _font('semibold');
  late final pw.Font _bold = _font('bold');
  late final pw.Font _display = _font('display');

  late final List<DayExpenseBreakdown> simpleDays = LedgerEngine.dayExpenseBreakdown(
    tour,
    from: scope == 'full' ? null : periodStart,
    to: scope == 'full' ? null : periodEnd,
  );

  bool get isSimple => style != 'detailed';

  pw.Font _font(String key) =>
      pw.Font.ttf(ByteData.sublistView(fonts[key] ?? fonts['regular']!));

  pw.TextStyle get body => pw.TextStyle(
    font: _regular,
    fontSize: 8.8,
    color: _ink,
    lineSpacing: 2.2,
  );
  pw.TextStyle get bodyMuted => body.copyWith(color: _muted);
  pw.TextStyle get small => body.copyWith(fontSize: 7.4, lineSpacing: 1.8);
  pw.TextStyle get smallMuted => small.copyWith(color: _muted);
  pw.TextStyle get label => pw.TextStyle(
    font: _semibold,
    fontSize: 7,
    color: _muted,
    letterSpacing: 0.9,
  );
  pw.TextStyle get strong => pw.TextStyle(
    font: _semibold,
    fontSize: 8.8,
    color: _ink,
  );
  pw.TextStyle get display => pw.TextStyle(
    font: _display,
    fontSize: 25,
    color: _ink,
    lineSpacing: 1,
  );

  List<DayLedger> _periodDays() {
    if (scope == 'full') {
      return LedgerEngine.days(tour, includeEmptyDays: false);
    }
    final all = LedgerEngine.days(tour, includeEmptyDays: true);
    final inPeriod = all
        .where(
          (day) =>
              day.date.compareTo(periodStart) >= 0 &&
              day.date.compareTo(periodEnd) <= 0,
        )
        .toList();
    if (scope == 'day') return inPeriod.take(1).toList();
    return inPeriod.where((day) => day.hasActivity).toList();
  }

  List<Expense> _periodExpenses() {
    final list = tour.expenses
        .where(
          (expense) =>
              scope == 'full' ||
              (expense.date.compareTo(periodStart) >= 0 &&
                  expense.date.compareTo(periodEnd) <= 0),
        )
        .toList();
    list.sort((a, b) {
      final date = a.date.compareTo(b.date);
      if (date != 0) return date;
      final time = a.time.compareTo(b.time);
      if (time != 0) return time;
      return a.createdAt.compareTo(b.createdAt);
    });
    return list;
  }

  List<Advance> _periodAdvances() {
    final list = tour.advances
        .where(
          (advance) =>
              scope == 'full' ||
              (advance.date.compareTo(periodStart) >= 0 &&
                  advance.date.compareTo(periodEnd) <= 0),
        )
        .toList();
    list.sort((a, b) => a.date.compareTo(b.date));
    return list;
  }

  List<({Expense expense, Refund refund})> _periodRefunds() {
    final list = <({Expense expense, Refund refund})>[];
    for (final expense in tour.expenses) {
      for (final refund in expense.refunds) {
        if (scope == 'full' ||
            (refund.date.compareTo(periodStart) >= 0 &&
                refund.date.compareTo(periodEnd) <= 0)) {
          list.add((expense: expense, refund: refund));
        }
      }
    }
    list.sort((a, b) => a.refund.date.compareTo(b.refund.date));
    return list;
  }

  String get scopeLabel => switch (scope) {
    'day' => 'DAY STATEMENT (PERIOD)',
    'range' => 'PERIOD STATEMENT',
    _ => 'COMPLETE TOUR STATEMENT',
  };

  Future<_RenderedReport> render({required int? totalPages}) async {
    final document = pw.Document(
      title: isSimple
          ? '${tour.primaryLabel} Day-Wise Expense Summary'
          : 'Travel, Conveyance & Daily Expense Statement $reportNumber',
      author: profile.companyName.isEmpty ? 'Tour Expense Tracker' : profile.companyName,
      subject:
          '${tour.primaryLabel} · ${formatDateLong(periodStart)} to ${formatDateLong(periodEnd)}',
      creator: 'Tour Expense Tracker $appVersion',
      theme: pw.ThemeData.withFont(base: _regular, bold: _bold),
    );
    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(34, 28, 34, 34),
        maxPages: 300,
        header: (context) => context.pageNumber == 1
            ? pw.SizedBox.shrink()
            : _continuationHeader(context),
        footer: (context) => _footer(context, totalPages),
        build: (context) => isSimple ? _simpleContent(context) : _content(context),
      ),
    );
    final bytes = await document.save();
    return _RenderedReport(
      bytes: bytes,
      pageCount: document.document.pdfPageList.pages.length,
    );
  }

  List<pw.Widget> _content(pw.Context context) {
    return [
      _masthead(),
      pw.SizedBox(height: 18),
      _tourHeading(),
      pw.SizedBox(height: 14),
      _tourMeta(),
      pw.SizedBox(height: 18),
      _sectionTitle('Summary'),
      pw.SizedBox(height: 7),
      _summaryBlock(),
      pw.SizedBox(height: 15),
      _sectionTitle('Day-wise summary'),
      pw.SizedBox(height: 6),
      _dayTable(),
      pw.SizedBox(height: 16),
      _sectionTitle('Expenses'),
      pw.SizedBox(height: 6),
      _expenseTable(),
      pw.SizedBox(height: 16),
      if (refunds.isNotEmpty) ...[
        if (refunds.length <= 12)
          pw.Row(
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    _sectionTitle('Refunds'),
                    pw.SizedBox(height: 6),
                    _refundTable(),
                  ],
                ),
              ),
            ],
          )
        else ...[
          _sectionTitle('Refunds'),
          pw.SizedBox(height: 6),
          _refundTable(),
        ],
        pw.SizedBox(height: 16),
      ],
      pw.Row(
        children: [
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                _sectionTitle('Category summary'),
                pw.SizedBox(height: 6),
                _categoryTable(),
              ],
            ),
          ),
        ],
      ),
      pw.SizedBox(height: 16),
      if (advances.length <= 12)
        pw.Row(
          children: [
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  _sectionTitle('Advances'),
                  pw.SizedBox(height: 6),
                  _advanceTable(),
                ],
              ),
            ),
          ],
        )
      else ...[
        _sectionTitle('Advances'),
        pw.SizedBox(height: 6),
        _advanceTable(),
      ],
      pw.SizedBox(height: 18),
      _settlementBlock(),
      pw.SizedBox(height: 16),
      pw.Row(
        children: [
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                _declaration(),
                pw.SizedBox(height: 18),
                _signatures(),
              ],
            ),
          ),
        ],
      ),
      if (includeReceipts && receiptImages.isNotEmpty) ...[
        pw.NewPage(),
        _receiptAppendix(),
      ] else ...[
        pw.SizedBox(height: 12),
        pw.Text(
          includeReceipts
              ? 'Receipt appendix: no receipt images were included in this statement.'
              : 'Receipt appendix not included in this copy.',
          style: smallMuted,
        ),
      ],
    ];
  }

  List<pw.Widget> _simpleContent(pw.Context context) {
    final totalCount = simpleDays.fold<int>(0, (sum, d) => sum + d.itemCount);
    final widgets = <pw.Widget>[
      _simpleHeader(),
      pw.SizedBox(height: 14),
    ];

    if (simpleDays.isEmpty) {
      widgets.add(
        pw.Container(
          width: double.infinity,
          padding: const pw.EdgeInsets.all(18),
          decoration: pw.BoxDecoration(
            color: _mist,
            borderRadius: pw.BorderRadius.circular(8),
            border: pw.Border.all(color: _line, width: 0.7),
          ),
          child: pw.Text(
            'No expenses recorded in this period.',
            style: bodyMuted,
          ),
        ),
      );
    } else {
      for (final day in simpleDays) {
        final card = _simpleDayCard(day);
        final rowCount = day.items.length + day.refunds.length;
        widgets.add(
          rowCount <= 14
              ? pw.Row(children: [pw.Expanded(child: card)])
              : card,
        );
        widgets.add(pw.SizedBox(height: 12));
      }
      widgets.add(_simpleGrandTotal(simpleDays.length, totalCount));
    }

    if (includeReceipts && receiptImages.isNotEmpty) {
      widgets.add(pw.NewPage());
      widgets.add(_receiptAppendix());
    }
    return widgets;
  }

  pw.Widget _simpleHeader() {
    final place = tour.destination.trim().isEmpty ? tour.title : tour.destination;
    final subtitleParts = <String>[
      if (tour.destination.trim().isNotEmpty && tour.title.trim().isNotEmpty)
        tour.title.trim(),
      periodStart == periodEnd
          ? formatDateDayFull(periodStart)
          : '${formatDateDayFull(periodStart)} – ${formatDateDayFull(periodEnd)}',
    ];
    final byline = <String>[
      if (profile.employeeName.trim().isNotEmpty) profile.employeeName.trim(),
      if (profile.companyName.trim().isNotEmpty) profile.companyName.trim(),
    ].join(' · ');
    final tripDescription = tour.notes.trim().isNotEmpty
        ? tour.notes.trim()
        : tour.purpose.trim();
    final negative = summary.remainingPaise < 0;

    return pw.Container(
      padding: const pw.EdgeInsets.all(14),
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        borderRadius: pw.BorderRadius.circular(10),
        border: pw.Border.all(color: _line, width: 0.8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Container(width: 3.5, height: 32, color: _blue),
              pw.SizedBox(width: 9),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      place,
                      style: pw.TextStyle(
                        font: _display,
                        fontSize: 17,
                        color: _ink,
                      ),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      subtitleParts.join(' · '),
                      style: bodyMuted.copyWith(fontSize: 8.5),
                    ),
                    if (byline.isNotEmpty) ...[
                      pw.SizedBox(height: 2),
                      pw.Text(byline, style: smallMuted),
                    ],
                    if (tripDescription.isNotEmpty) ...[
                      pw.SizedBox(height: 3),
                      pw.Text(
                        tripDescription,
                        style: small.copyWith(color: _ink),
                      ),
                    ],
                  ],
                ),
              ),
              pw.SizedBox(width: 10),
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: pw.BoxDecoration(
                  color: _sky,
                  borderRadius: pw.BorderRadius.circular(20),
                ),
                child: pw.Text(
                  'DAY-WISE SUMMARY',
                  style: pw.TextStyle(
                    font: _semibold,
                    fontSize: 6.8,
                    color: _deep,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 10),
          pw.Container(height: 0.6, color: _line),
          pw.SizedBox(height: 9),
          pw.Row(
            children: [
              _simpleStatPill(
                scope == 'full' ? 'Advance given' : 'Given in period',
                formatPaise(summary.givenPaise),
                _deep,
                _mist,
              ),
              pw.SizedBox(width: 8),
              _simpleStatPill(
                'Total spent',
                formatPaise(summary.spentPaise),
                _ink,
                _mist,
              ),
              pw.SizedBox(width: 8),
              _simpleStatPill(
                negative ? 'Extra spent' : 'Remaining',
                formatPaise(summary.remainingPaise),
                negative ? _red : _mint,
                negative ? _redSoft : _mintSoft,
              ),
            ],
          ),
        ],
      ),
    );
  }

  pw.Widget _simpleStatPill(
    String labelText,
    String valueText,
    PdfColor valueColor,
    PdfColor bg,
  ) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: pw.BoxDecoration(
          color: bg,
          borderRadius: pw.BorderRadius.circular(7),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              labelText.toUpperCase(),
              style: pw.TextStyle(
                font: _semibold,
                fontSize: 6.2,
                color: _muted,
                letterSpacing: 0.6,
              ),
            ),
            pw.SizedBox(height: 2),
            pw.Text(
              valueText,
              style: pw.TextStyle(
                font: _bold,
                fontSize: 11.5,
                color: valueColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  pw.Widget _simpleDayCard(DayExpenseBreakdown day) {
    final rows = <pw.TableRow>[
      pw.TableRow(
        decoration: pw.BoxDecoration(color: _mist),
        children: [
          _cell('Expense / Category', align: pw.Alignment.centerLeft, strong: true, color: _muted),
          _cell('Count', align: pw.Alignment.centerRight, strong: true, color: _muted),
          _cell('Amount', align: pw.Alignment.centerRight, strong: true, color: _muted),
        ],
      ),
      for (var index = 0; index < day.items.length; index++)
        pw.TableRow(
          decoration: pw.BoxDecoration(
            color: index.isEven ? PdfColors.white : _mist.withAlpha(0.55),
          ),
          children: [
            _simpleCategoryCell(day.items[index]),
            _cell('${day.items[index].count}'),
            _cell(formatPaise(day.items[index].grossPaise), strong: true),
          ],
        ),
      for (final refund in day.refunds)
        pw.TableRow(
          decoration: pw.BoxDecoration(color: _mintSoft),
          children: [
            _cell(
              'Refund (${refund.category.label})',
              align: pw.Alignment.centerLeft,
              color: _mint,
            ),
            _cell('${refund.count}', color: _mint),
            _cell(formatPaise(-refund.amountPaise), strong: true, color: _mint),
          ],
        ),
      pw.TableRow(
        decoration: pw.BoxDecoration(color: _sky),
        children: [
          _cell(
            'Total · ${formatDateDayFull(day.date)}',
            align: pw.Alignment.centerLeft,
            strong: true,
            color: _deep,
          ),
          _cell('${day.itemCount}', strong: true, color: _deep),
          _cell(formatPaise(day.netPaise), strong: true, color: _deep),
        ],
      ),
    ];

    return pw.Container(
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        borderRadius: pw.BorderRadius.circular(8),
        border: pw.Border.all(color: _line, width: 0.7),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: pw.BoxDecoration(
              color: _navy,
              borderRadius: const pw.BorderRadius.vertical(top: pw.Radius.circular(7.5)),
            ),
            child: pw.Row(
              children: [
                pw.Expanded(
                  child: pw.Text(
                    '${formatDateDayFull(day.date)} · ${formatWeekday(day.date)}',
                    style: pw.TextStyle(
                      font: _semibold,
                      fontSize: 9.2,
                      color: PdfColors.white,
                    ),
                  ),
                ),
                pw.Text(
                  '${day.itemCount} item${day.itemCount == 1 ? '' : 's'} · ${formatPaise(day.netPaise)}',
                  style: pw.TextStyle(
                    font: _semibold,
                    fontSize: 8.4,
                    color: _sky,
                  ),
                ),
              ],
            ),
          ),
          pw.Table(
            columnWidths: {
              0: const pw.FlexColumnWidth(4.8),
              1: const pw.FlexColumnWidth(1.2),
              2: const pw.FlexColumnWidth(2.0),
            },
            border: pw.TableBorder(
              horizontalInside: pw.BorderSide(color: _line, width: 0.5),
            ),
            children: rows,
          ),
        ],
      ),
    );
  }

  pw.Widget _simpleCategoryCell(DayCategoryItem item) {
    return pw.Container(
      alignment: pw.Alignment.centerLeft,
      padding: const pw.EdgeInsets.symmetric(horizontal: 9, vertical: 6.5),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        mainAxisSize: pw.MainAxisSize.min,
        children: [
          pw.Text(
            item.category.label,
            style: pw.TextStyle(
              font: _semibold,
              fontSize: 8.6,
              color: _ink,
            ),
          ),
          if (item.descriptions.isNotEmpty) ...[
            pw.SizedBox(height: 1.5),
            pw.Text(
              item.descriptions.join(' · '),
              style: pw.TextStyle(
                font: _regular,
                fontSize: 7.4,
                color: _muted,
              ),
            ),
          ],
        ],
      ),
    );
  }

  pw.Widget _simpleGrandTotal(int dayCount, int itemCount) {
    final negative = summary.remainingPaise < 0;
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: pw.BoxDecoration(
        color: _navy,
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Row(
        children: [
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'TOTAL SPENT ($dayCount day${dayCount == 1 ? '' : 's'} · $itemCount item${itemCount == 1 ? '' : 's'})',
                  style: pw.TextStyle(
                    font: _semibold,
                    fontSize: 8.6,
                    color: PdfColors.white,
                    letterSpacing: 0.4,
                  ),
                ),
                if (summary.givenPaise > 0 || negative) ...[
                  pw.SizedBox(height: 2),
                  pw.Text(
                    negative
                        ? 'Extra spent beyond advance: ${formatPaise(-summary.remainingPaise)}'
                        : 'Remaining advance balance: ${formatPaise(summary.remainingPaise)}',
                    style: pw.TextStyle(
                      font: _regular,
                      fontSize: 7.4,
                      color: _sky,
                    ),
                  ),
                ],
              ],
            ),
          ),
          pw.Text(
            formatPaise(summary.spentPaise),
            style: pw.TextStyle(
              font: _display,
              fontSize: 14,
              color: PdfColors.white,
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _masthead() {
    final company = profile.companyName.trim().isEmpty
        ? 'TOUR EXPENSE TRACKER'
        : profile.companyName.trim().toUpperCase();
    final logo = _logoImage();
    return pw.Container(
      padding: const pw.EdgeInsets.all(16),
      decoration: pw.BoxDecoration(
        color: _navy,
        borderRadius: pw.BorderRadius.circular(10),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              if (logo != null)
                pw.Container(
                  width: 42,
                  height: 42,
                  margin: const pw.EdgeInsets.only(right: 10),
                  padding: const pw.EdgeInsets.all(4),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.white,
                    borderRadius: pw.BorderRadius.circular(8),
                  ),
                  child: pw.Image(logo, fit: pw.BoxFit.contain),
                )
              else
                pw.Container(
                  width: 42,
                  height: 42,
                  margin: const pw.EdgeInsets.only(right: 10),
                  alignment: pw.Alignment.center,
                  decoration: pw.BoxDecoration(
                    color: _blue,
                    borderRadius: pw.BorderRadius.circular(10),
                  ),
                  child: pw.Text(
                    _initials(company),
                    style: pw.TextStyle(
                      font: _display,
                      fontSize: 15,
                      color: PdfColors.white,
                    ),
                  ),
                ),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      company,
                      maxLines: 2,
                      style: pw.TextStyle(
                        font: _semibold,
                        fontSize: 10.5,
                        color: PdfColors.white,
                        letterSpacing: 0.3,
                      ),
                    ),
                    if (profile.companyAddress.trim().isNotEmpty) ...[
                      pw.SizedBox(height: 2),
                      pw.Text(
                        profile.companyAddress.trim(),
                        maxLines: 2,
                        style: pw.TextStyle(
                          font: _regular,
                          fontSize: 7.2,
                          color: _sky,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              pw.SizedBox(width: 14),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    'TRAVEL, CONVEYANCE & EXPENSE STATEMENT',
                    style: pw.TextStyle(
                      font: _bold,
                      fontSize: 7.5,
                      color: _sky,
                      letterSpacing: 0.9,
                    ),
                  ),
                  pw.SizedBox(height: 3),
                  pw.Text(
                    reportNumber,
                    style: pw.TextStyle(
                      font: _medium,
                      fontSize: 7.4,
                      color: PdfColors.white,
                    ),
                  ),
                  pw.SizedBox(height: 2),
                  pw.Text(
                    scopeLabel,
                    style: pw.TextStyle(
                      font: _regular,
                      fontSize: 6.4,
                      color: _sky,
                      letterSpacing: 0.7,
                    ),
                  ),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 13),
          pw.Container(height: 2, width: 46, color: _blue),
          pw.SizedBox(height: 10),
          pw.Text(
            tour.destination.trim().isEmpty ? tour.title : tour.destination,
            style: pw.TextStyle(
              font: _display,
              fontSize: 25,
              color: PdfColors.white,
            ),
          ),
          pw.SizedBox(height: 2),
          pw.Text(
            tour.title,
            style: pw.TextStyle(
              font: _medium,
              fontSize: 10,
              color: _sky,
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _tourHeading() {
    final employee = profile.employeeName.trim().isEmpty
        ? 'Employee not set'
        : profile.employeeName.trim();
    final details = <String>[
      if (profile.employeeCode.trim().isNotEmpty) profile.employeeCode.trim(),
      if (profile.designation.trim().isNotEmpty) profile.designation.trim(),
      if (profile.department.trim().isNotEmpty) profile.department.trim(),
    ];
    final span = LedgerEngine.financialSpan(tour);
    final periodLabel = scope == 'full'
        ? (span.hasOutsideTransactions
            ? '${formatDateLong(tour.startDate)} – ${formatDateLong(tour.endDate)} (financial records ${formatDateLong(periodStart)} – ${formatDateLong(periodEnd)})'
            : '${formatDateLong(tour.startDate)} – ${formatDateLong(tour.endDate)}')
        : 'Report period: ${formatDateLong(periodStart)} – ${formatDateLong(periodEnd)} · Travel dates: ${formatDateLong(tour.startDate)} – ${formatDateLong(tour.endDate)}';
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'TRAVEL, CONVEYANCE & DAILY EXPENSE STATEMENT',
          style: pw.TextStyle(
            font: _display,
            fontSize: 13.5,
            color: _ink,
          ),
        ),
        pw.SizedBox(height: 4),
        pw.Row(
          children: [
            pw.Expanded(
              child: pw.Text(
                periodLabel,
                style: strong.copyWith(fontSize: 8.2),
              ),
            ),
            pw.SizedBox(width: 8),
            pw.Container(
              padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: pw.BoxDecoration(
                color: _sky,
                borderRadius: pw.BorderRadius.circular(20),
              ),
              child: pw.Text(
                '${tour.dayCount} travel day${tour.dayCount == 1 ? '' : 's'}',
                style: pw.TextStyle(
                  font: _medium,
                  fontSize: 6.8,
                  color: _deep,
                ),
              ),
            ),
            if (tour.status == TourStatus.completed) ...[
              pw.SizedBox(width: 6),
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: pw.BoxDecoration(
                  color: _mintSoft,
                  borderRadius: pw.BorderRadius.circular(20),
                ),
                child: pw.Text(
                  'COMPLETED',
                  style: pw.TextStyle(
                    font: _semibold,
                    fontSize: 6.2,
                    color: _mint,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ],
        ),
        pw.SizedBox(height: 5),
        pw.Text(
          '$employee${details.isEmpty ? '' : ' · ${details.join(' · ')}'}',
          style: bodyMuted,
        ),
      ],
    );
  }

  pw.Widget _tourMeta() {
    return pw.Container(
      padding: const pw.EdgeInsets.all(11),
      decoration: pw.BoxDecoration(
        color: _mist,
        borderRadius: pw.BorderRadius.circular(8),
        border: pw.Border.all(color: _line, width: 0.5),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Expanded(
            child: _metaCell(
              'PURPOSE',
              tour.purpose.trim().isEmpty ? 'Not specified' : tour.purpose,
            ),
          ),
          pw.SizedBox(width: 12),
          pw.Expanded(
            child: _metaCell(
              'PROJECT / REFERENCE',
              tour.projectRef.trim().isEmpty ? 'Not specified' : tour.projectRef,
            ),
          ),
          pw.SizedBox(width: 12),
          pw.Expanded(
            child: _metaCell(
              'GENERATED',
              '${formatDateLong(isoDate(generatedAt.toLocal()))}\n'
                  '${_timeLabel(generatedAt.toLocal())} · v$appVersion',
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _metaCell(String heading, String value) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(heading, style: label),
        pw.SizedBox(height: 3),
        pw.Text(value, style: strong.copyWith(fontSize: 8.2)),
      ],
    );
  }

  pw.Widget _sectionTitle(String title) {
    return pw.Row(
      children: [
        pw.Container(width: 3, height: 12, color: _blue),
        pw.SizedBox(width: 6),
        pw.Text(
          title.toUpperCase(),
          style: pw.TextStyle(
            font: _semibold,
            fontSize: 8,
            color: _deep,
            letterSpacing: 0.9,
          ),
        ),
      ],
    );
  }

  pw.Widget _summaryBlock() {
    final negative = summary.remainingPaise < 0;
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        borderRadius: pw.BorderRadius.circular(9),
        border: pw.Border.all(color: _line, width: 0.7),
      ),
      child: pw.Column(
        children: [
          pw.Row(
            children: [
              _heroStat(
                'Given amount',
                summary.givenPaise,
                scope == 'full'
                    ? 'Total company advances'
                    : 'Opening + advances in period',
                _deep,
              ),
              pw.SizedBox(width: 9),
              _heroStat(
                'Remaining',
                summary.remainingPaise,
                negative
                    ? 'Extra spent'
                    : (summary.remainingPaise == 0 ? 'No balance' : 'Unspent advance'),
                negative ? _red : _mint,
                tint: negative ? _redSoft : _mintSoft,
              ),
              pw.SizedBox(width: 9),
              _heroStat('Spent amount', summary.spentPaise, 'Gross less refunds', _ink),
            ],
          ),
          pw.SizedBox(height: 10),
          pw.Container(height: 0.6, color: _line),
          pw.SizedBox(height: 9),
          pw.Row(
            children: [
              _miniStat('Gross expenses', summary.grossPaise, _ink),
              _miniStat('Refunds', -summary.refundsPaise, _mint),
              _miniStat('Opening balance', summary.openingPaise, _muted),
              _miniStat('Closing balance', summary.closingPaise, negative ? _red : _ink),
              _miniStat(
                'Receipts',
                0,
                _muted,
                text: '${summary.expensesWithReceipts} of ${summary.expenseCount}',
              ),
            ],
          ),
          pw.SizedBox(height: 10),
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: pw.BoxDecoration(
              color: negative ? _redSoft : (summary.remainingPaise == 0 ? _mintSoft : _amberSoft),
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Row(
              children: [
                pw.Expanded(
                  child: pw.Text(
                    summary.settlementTitle,
                    style: pw.TextStyle(
                      font: _semibold,
                      fontSize: 8.4,
                      color: negative ? _red : (summary.remainingPaise == 0 ? _mint : _amber),
                    ),
                  ),
                ),
                pw.Text(
                  formatPaise(summary.remainingPaise, plus: true),
                  style: pw.TextStyle(
                    font: _bold,
                    fontSize: 9.2,
                    color: negative ? _red : (summary.remainingPaise == 0 ? _mint : _amber),
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Align(
            alignment: pw.Alignment.centerLeft,
            child: pw.Text(
              'For period statements, Given amount = opening balance + advances recorded in the period.',
              style: smallMuted,
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _heroStat(
    String label,
    int paise,
    String caption,
    PdfColor valueColor, {
    PdfColor? tint,
  }) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(9),
        decoration: pw.BoxDecoration(
          color: tint ?? _mist,
          borderRadius: pw.BorderRadius.circular(7),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              label.toUpperCase(),
              style: pw.TextStyle(
                font: _semibold,
                fontSize: 6.4,
                color: _muted,
                letterSpacing: 0.7,
              ),
            ),
            pw.SizedBox(height: 3),
            pw.Text(
              formatPaise(paise),
              style: pw.TextStyle(
                font: _bold,
                fontSize: 15,
                color: valueColor,
              ),
            ),
            pw.SizedBox(height: 2),
            pw.Text(
              caption,
              style: pw.TextStyle(
                font: _regular,
                fontSize: 6.3,
                color: _muted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  pw.Widget _miniStat(
    String label,
    int paise,
    PdfColor color, {
    String suffix = '',
    String? text,
  }) {
    final value = text ?? formatPaise(paise);
    return pw.Expanded(
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            label.toUpperCase(),
            style: pw.TextStyle(
              font: _medium,
              fontSize: 5.9,
              color: _muted,
              letterSpacing: 0.5,
            ),
          ),
          pw.SizedBox(height: 2),
          pw.Text(
            '$value$suffix',
            style: pw.TextStyle(
              font: _semibold,
              fontSize: 7.8,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _dayTable() {
    final rows = <pw.TableRow>[
      _tableHeader([
        'Date',
        'Opening',
        'Advances',
        'Gross',
        'Refunds',
        'Net spent',
        'Closing',
      ]),
    ];
    if (days.isEmpty) {
      rows.add(
        pw.TableRow(
          children: [
            _cell('No transactions in this period', align: pw.Alignment.centerLeft),
            _cell(''), _cell(''), _cell(''), _cell(''), _cell(''), _cell(''),
          ],
        ),
      );
    } else {
      for (var index = 0; index < days.length; index++) {
        final day = days[index];
        rows.add(
          pw.TableRow(
            decoration: pw.BoxDecoration(
              color: index.isEven ? PdfColors.white : _mist,
            ),
            children: [
              _cell(
                '${formatDateShort(day.date)}\n${formatWeekday(day.date).substring(0, 3)}',
                align: pw.Alignment.centerLeft,
                boldFirstLine: true,
              ),
              _cell(formatPaise(day.openingPaise)),
              _cell(formatPaise(day.advancesPaise, plus: true)),
              _cell(formatPaise(day.grossPaise)),
              _cell(formatPaise(-day.refundsPaise)),
              _cell(formatPaise(day.spentPaise), strong: true),
              _cell(
                formatPaise(day.closingPaise),
                strong: true,
                color: day.closingPaise < 0 ? _red : _ink,
              ),
            ],
          ),
        );
      }
      rows.add(
        pw.TableRow(
          decoration: pw.BoxDecoration(color: _sky),
          children: [
            _cell('Total', boldFirstLine: true, align: pw.Alignment.centerLeft),
            _cell(formatPaise(summary.openingPaise), strong: true),
            _cell(formatPaise(summary.advancesInPeriodPaise), strong: true),
            _cell(formatPaise(summary.grossPaise), strong: true),
            _cell(formatPaise(-summary.refundsPaise), strong: true),
            _cell(formatPaise(summary.spentPaise), strong: true),
            _cell(
              formatPaise(summary.closingPaise),
              strong: true,
              color: summary.closingPaise < 0 ? _red : _ink,
            ),
          ],
        ),
      );
    }
    return pw.Table(
      columnWidths: {
        0: const pw.FlexColumnWidth(1.5),
        1: const pw.FlexColumnWidth(1.1),
        2: const pw.FlexColumnWidth(1.1),
        3: const pw.FlexColumnWidth(1.05),
        4: const pw.FlexColumnWidth(1.0),
        5: const pw.FlexColumnWidth(1.1),
        6: const pw.FlexColumnWidth(1.1),
      },
      border: pw.TableBorder(
        horizontalInside: pw.BorderSide(color: _line, width: 0.5),
      ),
      children: rows,
    );
  }

  pw.Widget _expenseTable() {
    final rows = <pw.TableRow>[
      _tableHeader(
        ['Sr.', 'Date', 'Category', 'Particulars', 'Bill / Receipt Ref.', 'Amount ₹'],
        leftAlignCount: 5,
      ),
    ];
    if (expenses.isEmpty && refunds.isEmpty) {
      rows.add(
        pw.TableRow(
          children: [
            _cell('—', align: pw.Alignment.centerLeft),
            _cell('—', align: pw.Alignment.centerLeft),
            _cell('—', align: pw.Alignment.centerLeft),
            _cell('No expenses or refunds recorded in this period', align: pw.Alignment.centerLeft),
            _cell('—', align: pw.Alignment.centerLeft),
            _cell('₹0.00'),
          ],
        ),
      );
    } else {
      final allDates = <String>{
        for (final e in expenses) e.date,
        for (final r in refunds) r.refund.date,
      }.toList()
        ..sort();
      var srNo = 0;
      for (final date in allDates) {
        final dayExpenses = expenses.where((e) => e.date == date).toList();
        final dayRefunds = refunds.where((r) => r.refund.date == date).toList();
        var dayGross = 0;
        var dayRefundTotal = 0;

        for (final expense in dayExpenses) {
          srNo++;
          dayGross += expense.amountPaise;
          final particulars = [
            expense.particularsSummary,
            expense.paymentMethod.label,
            if (expense.notes.trim().isNotEmpty) expense.notes.trim(),
          ].join(' · ');
          final receiptText = expense.receipts.isEmpty
              ? 'No receipt'
              : '${expense.receipts.length} receipt${expense.receipts.length == 1 ? '' : 's'}';
          final billRef = expense.billRef.trim().isEmpty
              ? receiptText
              : '${expense.billRef.trim()}\n$receiptText';

          rows.add(
            pw.TableRow(
              decoration: pw.BoxDecoration(
                color: srNo.isOdd ? PdfColors.white : _mist,
              ),
              children: [
                _cell('$srNo', align: pw.Alignment.centerLeft, strong: true),
                _cell(
                  '${formatDateShort(expense.date)}'
                  '${expense.time.isEmpty ? '' : '\n${formatTime(expense.time)}'}',
                  align: pw.Alignment.centerLeft,
                ),
                _cell(expense.category.label, align: pw.Alignment.centerLeft, strong: true),
                _cell(particulars, align: pw.Alignment.centerLeft),
                _cell(
                  billRef,
                  align: pw.Alignment.centerLeft,
                  color: expense.receipts.isEmpty ? _amber : _ink,
                ),
                _cell(formatPaise(expense.amountPaise), strong: true),
              ],
            ),
          );
        }

        for (final item in dayRefunds) {
          srNo++;
          dayRefundTotal += item.refund.amountPaise;
          final detail = item.refund.reason.trim().isEmpty
              ? 'Refund for ${item.expense.title} (${formatDateShort(item.expense.date)})'
              : 'Refund for ${item.expense.title}: ${item.refund.reason.trim()}';
          rows.add(
            pw.TableRow(
              decoration: pw.BoxDecoration(color: _mintSoft),
              children: [
                _cell('$srNo', align: pw.Alignment.centerLeft, color: _mint),
                _cell(formatDateShort(item.refund.date), align: pw.Alignment.centerLeft, color: _mint),
                _cell('Refund', align: pw.Alignment.centerLeft, strong: true, color: _mint),
                _cell(detail, align: pw.Alignment.centerLeft, color: _mint),
                _cell('Adjustment', align: pw.Alignment.centerLeft, color: _mint),
                _cell(formatPaise(-item.refund.amountPaise), strong: true, color: _mint),
              ],
            ),
          );
        }

        final dayNet = dayGross - dayRefundTotal;
        final dayLabelText = dayRefundTotal > 0
            ? '${formatDateShort(date)} subtotal · Gross ${formatPaise(dayGross)} · Refunds ${formatPaise(-dayRefundTotal)}'
            : '${formatDateShort(date)} daily subtotal';
        rows.add(
          pw.TableRow(
            decoration: pw.BoxDecoration(color: _sky),
            children: [
              _cell('', align: pw.Alignment.centerLeft),
              _cell(formatDateShort(date), align: pw.Alignment.centerLeft, strong: true, color: _deep),
              _cell('Day Net', align: pw.Alignment.centerLeft, strong: true, color: _deep),
              _cell(dayLabelText, align: pw.Alignment.centerLeft, color: _deep),
              _cell('${dayExpenses.length} item${dayExpenses.length == 1 ? '' : 's'}', align: pw.Alignment.centerLeft, color: _deep),
              _cell(formatPaise(dayNet), strong: true, color: _deep),
            ],
          ),
        );
      }

      rows.add(
        pw.TableRow(
          decoration: pw.BoxDecoration(color: _navy),
          children: [
            _cell('', align: pw.Alignment.centerLeft, color: PdfColors.white),
            _cell('Total', align: pw.Alignment.centerLeft, strong: true, color: PdfColors.white),
            _cell('${summary.expenseCount} exp.', align: pw.Alignment.centerLeft, color: PdfColors.white),
            _cell(
              'Gross ${formatPaise(summary.grossPaise)}'
              '${summary.refundsPaise > 0 ? ' · Refunds ${formatPaise(-summary.refundsPaise)}' : ''}',
              align: pw.Alignment.centerLeft,
              color: PdfColors.white,
            ),
            _cell(
              '${summary.expensesWithReceipts}/${summary.expenseCount} rcpt',
              align: pw.Alignment.centerLeft,
              color: PdfColors.white,
            ),
            _cell(formatPaise(summary.spentPaise), strong: true, color: PdfColors.white),
          ],
        ),
      );
    }
    return pw.Table(
      columnWidths: {
        0: const pw.FlexColumnWidth(0.55),
        1: const pw.FlexColumnWidth(1.05),
        2: const pw.FlexColumnWidth(1.45),
        3: const pw.FlexColumnWidth(3.35),
        4: const pw.FlexColumnWidth(1.35),
        5: const pw.FlexColumnWidth(1.3),
      },
      border: pw.TableBorder(
        horizontalInside: pw.BorderSide(color: _line, width: 0.5),
      ),
      children: rows,
    );
  }

  pw.Widget _refundTable() {
    final rows = <pw.TableRow>[
      _tableHeader(
        ['Date', 'Original expense', 'Reason', 'Amount'],
        leftAlignCount: 3,
      ),
    ];
    for (var index = 0; index < refunds.length; index++) {
      final item = refunds[index];
      rows.add(
        pw.TableRow(
          decoration: pw.BoxDecoration(
            color: index.isEven ? PdfColors.white : _mist,
          ),
          children: [
            _cell(formatDateShort(item.refund.date), align: pw.Alignment.centerLeft),
            _cell(
              '${formatDateShort(item.expense.date)} · ${item.expense.category.label}',
              align: pw.Alignment.centerLeft,
            ),
            _cell(
              item.refund.reason.isEmpty ? 'No reason recorded' : item.refund.reason,
              align: pw.Alignment.centerLeft,
              maxLines: 2,
            ),
            _cell(formatPaise(-item.refund.amountPaise), strong: true, color: _mint),
          ],
        ),
      );
    }
    return pw.Table(
      columnWidths: {
        0: const pw.FlexColumnWidth(1.1),
        1: const pw.FlexColumnWidth(2.4),
        2: const pw.FlexColumnWidth(3.4),
        3: const pw.FlexColumnWidth(1.2),
      },
      border: pw.TableBorder(
        horizontalInside: pw.BorderSide(color: _line, width: 0.5),
      ),
      children: rows,
    );
  }

  pw.Widget _categoryTable() {
    final total = categories.fold<int>(0, (sum, item) => sum + item.netPaise);
    final rows = <pw.TableRow>[
      _tableHeader(['Category', 'Gross', 'Refunds', 'Net', 'Share']),
    ];
    if (categories.isEmpty) {
      rows.add(
        pw.TableRow(
          children: [
            _cell('No categorised expenses in this period', align: pw.Alignment.centerLeft),
            _cell(''), _cell(''), _cell(''), _cell(''),
          ],
        ),
      );
    } else {
      for (var index = 0; index < categories.length; index++) {
        final item = categories[index];
        final share = total > 0 && item.netPaise > 0
            ? formatPercentTenths(usedPercentTenths(item.netPaise, total))
            : '—';
        rows.add(
          pw.TableRow(
            decoration: pw.BoxDecoration(
              color: index.isEven ? PdfColors.white : _mist,
            ),
            children: [
              _cell(item.category.label, align: pw.Alignment.centerLeft, strong: true),
              _cell(formatPaise(item.grossPaise)),
              _cell(formatPaise(-item.refundsPaise)),
              _cell(formatPaise(item.netPaise), strong: true),
              _cell(share),
            ],
          ),
        );
      }
      rows.add(
        pw.TableRow(
          decoration: pw.BoxDecoration(color: _sky),
          children: [
            _cell('Total net spend', align: pw.Alignment.centerLeft, boldFirstLine: true),
            _cell(formatPaise(summary.grossPaise), strong: true),
            _cell(formatPaise(-summary.refundsPaise), strong: true),
            _cell(formatPaise(summary.spentPaise), strong: true),
            _cell('100%', strong: true),
          ],
        ),
      );
    }
    return pw.Table(
      columnWidths: {
        0: const pw.FlexColumnWidth(3.2),
        1: const pw.FlexColumnWidth(1.25),
        2: const pw.FlexColumnWidth(1.1),
        3: const pw.FlexColumnWidth(1.25),
        4: const pw.FlexColumnWidth(0.9),
      },
      border: pw.TableBorder(
        horizontalInside: pw.BorderSide(color: _line, width: 0.5),
      ),
      children: rows,
    );
  }

  pw.Widget _advanceTable() {
    final rows = <pw.TableRow>[
      _tableHeader(
        ['Date', 'Method', 'Reference / note', 'Amount'],
        leftAlignCount: 3,
      ),
    ];
    if (advances.isEmpty) {
      rows.add(
        pw.TableRow(
          children: [
            _cell('—', align: pw.Alignment.centerLeft),
            _cell('—', align: pw.Alignment.centerLeft),
            _cell('No advances recorded in this period', align: pw.Alignment.centerLeft),
            _cell('₹0.00'),
          ],
        ),
      );
    } else {
      for (var index = 0; index < advances.length; index++) {
        final advance = advances[index];
        final note = advance.note.trim().isEmpty
            ? advance.reference
            : advance.note;
        rows.add(
          pw.TableRow(
            decoration: pw.BoxDecoration(
              color: index.isEven ? PdfColors.white : _mist,
            ),
            children: [
              _cell(formatDateShort(advance.date), align: pw.Alignment.centerLeft),
              _cell(advance.method.label, align: pw.Alignment.centerLeft),
              _cell(
                advance.reference.trim().isEmpty && note.trim().isEmpty
                    ? '—'
                    : [advance.reference, if (advance.note.trim().isNotEmpty) advance.note]
                          .where((value) => value.trim().isNotEmpty)
                          .join(' · '),
                align: pw.Alignment.centerLeft,
                maxLines: 2,
              ),
              _cell(formatPaise(advance.amountPaise), strong: true),
            ],
          ),
        );
      }
      rows.add(
        pw.TableRow(
          decoration: pw.BoxDecoration(color: _sky),
          children: [
            _cell('Total advances', align: pw.Alignment.centerLeft, boldFirstLine: true),
            _cell(''), _cell(''),
            _cell(formatPaise(summary.advancesInPeriodPaise), strong: true),
          ],
        ),
      );
    }
    return pw.Table(
      columnWidths: {
        0: const pw.FlexColumnWidth(1.2),
        1: const pw.FlexColumnWidth(1.2),
        2: const pw.FlexColumnWidth(4),
        3: const pw.FlexColumnWidth(1.3),
      },
      border: pw.TableBorder(
        horizontalInside: pw.BorderSide(color: _line, width: 0.5),
      ),
      children: rows,
    );
  }

  pw.Widget _settlementBlock() {
    final negative = summary.remainingPaise < 0;
    final color = negative ? _red : (summary.remainingPaise == 0 ? _mint : _amber);
    final soft = negative ? _redSoft : (summary.remainingPaise == 0 ? _mintSoft : _amberSoft);
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: soft,
        borderRadius: pw.BorderRadius.circular(8),
        border: pw.Border.all(color: color.withAlpha(0.2), width: 0.6),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'SETTLEMENT POSITION',
                  style: pw.TextStyle(
                    font: _semibold,
                    fontSize: 6.8,
                    color: color,
                    letterSpacing: 0.8,
                  ),
                ),
                pw.SizedBox(height: 3),
                pw.Text(
                  summary.settlementTitle,
                  style: pw.TextStyle(
                    font: _bold,
                    fontSize: 10,
                    color: color,
                  ),
                ),
                pw.SizedBox(height: 2),
                pw.Text(summary.settlementDetail, style: smallMuted),
              ],
            ),
          ),
          pw.SizedBox(width: 12),
          pw.Text(
            formatPaise(summary.remainingPaise, plus: true),
            style: pw.TextStyle(
              font: _display,
              fontSize: 20,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _declaration() {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: _mist,
        borderRadius: pw.BorderRadius.circular(6),
        border: pw.Border.all(color: _line, width: 0.5),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'DECLARATION',
            style: pw.TextStyle(
              font: _semibold,
              fontSize: 6.8,
              color: _deep,
              letterSpacing: 0.8,
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            'I confirm that the expenses listed in this statement were incurred for official company travel and that the information provided is accurate. This statement is a calculated summary only and does not imply company approval or payment.',
            style: small,
          ),
        ],
      ),
    );
  }

  pw.Widget _signatures() {
    final employee = profile.employeeName.trim().isEmpty
        ? 'Employee'
        : profile.employeeName.trim();
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(
          child: _signatureBlock(
            'EMPLOYEE SIGNATURE & DATE',
            employee,
            profile.designation.trim().isEmpty ? 'Employee' : profile.designation,
          ),
        ),
        pw.SizedBox(width: 18),
        pw.Expanded(
          child: _signatureBlock(
            'CHECKED BY',
            'Accounts / Reviewer',
            'Name & date',
          ),
        ),
        pw.SizedBox(width: 18),
        pw.Expanded(
          child: _signatureBlock(
            'APPROVED BY',
            'Approving Authority',
            'Name & date',
          ),
        ),
      ],
    );
  }

  pw.Widget _signatureBlock(String label, String name, String role) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          label,
          style: pw.TextStyle(
            font: _semibold,
            fontSize: 6.4,
            color: _muted,
            letterSpacing: 0.8,
          ),
        ),
        pw.SizedBox(height: 22),
        pw.Container(height: 0.7, color: _line),
        pw.SizedBox(height: 4),
        pw.Text(name, style: strong.copyWith(fontSize: 8)),
        pw.Text(role, style: smallMuted),
        pw.SizedBox(height: 7),
        pw.Text('Date: ____________________', style: smallMuted),
      ],
    );
  }

  pw.Widget _receiptAppendix() {
    final imageRows = <pw.TableRow>[];
    final blocks = <_ReceiptBlock>[];
    for (final expense in expenses) {
      final images = receiptImages[expense.id];
      if (images == null || images.isEmpty) continue;
      for (final image in images) {
        final decoded = _safeMemoryImage(image);
        if (decoded == null) continue;
        blocks.add(_ReceiptBlock(expense: expense, image: decoded));
      }
    }
    for (var index = 0; index < blocks.length; index += 2) {
      final left = blocks[index];
      final right = index + 1 < blocks.length ? blocks[index + 1] : null;
      imageRows.add(
        pw.TableRow(
          children: [
            _receiptCell(left),
            right == null ? pw.SizedBox() : _receiptCell(right),
          ],
        ),
      );
    }
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        _sectionTitle('Receipt appendix'),
        pw.SizedBox(height: 5),
        pw.Text(
          '${blocks.length} receipt image${blocks.length == 1 ? '' : 's'} included. '
          '${summary.expensesWithReceipts} of ${summary.expenseCount} expenses have at least one receipt; '
          '${summary.missingReceiptCount} without a receipt are listed in the expense table.',
          style: smallMuted,
        ),
        pw.SizedBox(height: 8),
        if (imageRows.isEmpty)
          pw.Text('No readable receipt images were available.', style: smallMuted)
        else
          pw.Table(
            columnWidths: {
              0: const pw.FlexColumnWidth(1),
              1: const pw.FlexColumnWidth(1),
            },
            border: pw.TableBorder(
              horizontalInside: pw.BorderSide(color: _line, width: 0.5),
              verticalInside: pw.BorderSide(color: _line, width: 0.5),
            ),
            children: imageRows,
          ),
      ],
    );
  }

  pw.Widget _receiptCell(_ReceiptBlock block) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(7),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Container(
            height: 142,
            width: double.infinity,
            alignment: pw.Alignment.center,
            color: _mist,
            child: pw.Image(block.image, fit: pw.BoxFit.contain),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            '${formatDateShort(block.expense.date)} · ${block.expense.category.label}',
            style: pw.TextStyle(
              font: _semibold,
              fontSize: 6.8,
              color: _deep,
            ),
          ),
          pw.SizedBox(height: 1),
          pw.Text(
            block.expense.title,
            maxLines: 1,
            style: pw.TextStyle(
              font: _regular,
              fontSize: 6.6,
              color: _muted,
            ),
          ),
          pw.Text(
            formatPaise(block.expense.amountPaise),
            style: pw.TextStyle(
              font: _semibold,
              fontSize: 7.2,
              color: _ink,
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _continuationHeader(pw.Context context) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 7),
      margin: const pw.EdgeInsets.only(bottom: 12),
      decoration: pw.BoxDecoration(
        border: pw.Border(bottom: pw.BorderSide(color: _line, width: 0.7)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            isSimple
                ? tour.primaryLabel
                : (profile.companyName.trim().isEmpty
                      ? 'Tour Expense Tracker'
                      : profile.companyName.trim()),
            style: pw.TextStyle(
              font: _semibold,
              fontSize: 8,
              color: _deep,
            ),
          ),
          pw.Text(
            isSimple
                ? 'DAY-WISE SUMMARY · $reportNumber'
                : 'TOUR EXPENSE STATEMENT · $reportNumber',
            style: pw.TextStyle(
              font: _medium,
              fontSize: 6.6,
              color: _muted,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _footer(pw.Context context, int? totalPages) {
    final total = totalPages == null ? '—' : '$totalPages';
    return pw.Container(
      margin: const pw.EdgeInsets.only(top: 12),
      padding: const pw.EdgeInsets.only(top: 6),
      decoration: pw.BoxDecoration(
        border: pw.Border(top: pw.BorderSide(color: _line, width: 0.7)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Expanded(
            child: pw.Text(
              '$reportNumber · generated ${formatDateLong(isoDate(generatedAt.toLocal()))}, '
              '${_timeLabel(generatedAt.toLocal())} · Tour Expense Tracker v$appVersion',
              style: pw.TextStyle(
                font: _regular,
                fontSize: 6.2,
                color: _muted,
              ),
            ),
          ),
          pw.SizedBox(width: 10),
          pw.Text(
            'Page ${context.pageNumber} of $total',
            style: pw.TextStyle(
              font: _medium,
              fontSize: 6.4,
              color: _muted,
            ),
          ),
        ],
      ),
    );
  }

  pw.TableRow _tableHeader(List<String> labels, {int leftAlignCount = 1}) {
    return pw.TableRow(
      repeat: true,
      decoration: pw.BoxDecoration(color: _navy),
      children: [
        for (var index = 0; index < labels.length; index++)
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 5.5),
            child: pw.Align(
              alignment: index < leftAlignCount
                  ? pw.Alignment.centerLeft
                  : pw.Alignment.centerRight,
              child: pw.Text(
                labels[index],
                style: pw.TextStyle(
                  font: _semibold,
                  fontSize: 6.6,
                  color: PdfColors.white,
                  letterSpacing: 0.2,
                ),
              ),
            ),
          ),
      ],
    );
  }

  pw.Widget _cell(
    String text, {
    pw.Alignment align = pw.Alignment.centerRight,
    bool strong = false,
    bool boldFirstLine = false,
    bool subLine = false,
    PdfColor? color,
    int? maxLines,
  }) {
    if (boldFirstLine && text.contains('\n')) {
      final parts = text.split('\n');
      return _pad(
        align,
        pw.Column(
          crossAxisAlignment: align == pw.Alignment.centerLeft
              ? pw.CrossAxisAlignment.start
              : pw.CrossAxisAlignment.end,
          children: [
            pw.Text(
              parts.first,
              style: pw.TextStyle(
                font: _semibold,
                fontSize: 7.4,
                color: color ?? _ink,
              ),
            ),
            pw.Text(
              parts.sublist(1).join(' '),
              style: pw.TextStyle(
                font: _regular,
                fontSize: 6.2,
                color: _muted,
              ),
            ),
          ],
        ),
      );
    }
    if (subLine && text.contains('\n')) {
      final parts = text.split('\n');
      return _pad(
        align,
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              parts.first,
              style: pw.TextStyle(
                font: _semibold,
                fontSize: 6.5,
                color: _deep,
                letterSpacing: 0.2,
              ),
            ),
            pw.SizedBox(height: 1),
            pw.Text(
              parts.sublist(1).join(' '),
              maxLines: maxLines,
              overflow: pw.TextOverflow.clip,
              style: pw.TextStyle(
                font: _regular,
                fontSize: 7.5,
                color: _ink,
              ),
            ),
          ],
        ),
      );
    }
    return _pad(
      align,
      pw.Text(
        text,
        textAlign: align == pw.Alignment.centerLeft
            ? pw.TextAlign.left
            : pw.TextAlign.right,
        maxLines: maxLines,
        overflow: maxLines == null ? null : pw.TextOverflow.clip,
        style: pw.TextStyle(
          font: strong || boldFirstLine ? _semibold : _regular,
          fontSize: strong || boldFirstLine ? 7.6 : 7.4,
          color: color ?? _ink,
        ),
      ),
    );
  }

  pw.Widget _pad(pw.Alignment align, pw.Widget child) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 4.2),
      child: pw.Align(alignment: align, child: child),
    );
  }

  pw.MemoryImage? _safeMemoryImage(Uint8List bytes) {
    try {
      return pw.MemoryImage(bytes);
    } catch (_) {
      return null;
    }
  }

  pw.MemoryImage? _logoImage() {
    final bytes = logoBytes;
    if (bytes == null || bytes.isEmpty) return null;
    return _safeMemoryImage(bytes);
  }

  String _initials(String value) {
    final parts = value
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'TE';
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length.clamp(0, 2)).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  String _timeLabel(DateTime value) {
    final hour = value.hour % 12 == 0 ? 12 : value.hour % 12;
    final minute = value.minute.toString().padLeft(2, '0');
    final suffix = value.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $suffix';
  }
}

class _ReceiptBlock {
  const _ReceiptBlock({required this.expense, required this.image});
  final Expense expense;
  final pw.MemoryImage image;
}
