import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../../app_scope.dart';
import '../../core/dates.dart';
import '../../core/ledger.dart';
import '../../core/money.dart';
import '../../models.dart';
import '../../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/receipt_bits.dart';
import 'tour_form_screen.dart';

String reportExportFileName(Tour? tour, ReportRecord record) {
  final rawPlace = tour?.primaryLabel.trim() ?? 'Tour';
  final safePlace = rawPlace
      .replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_')
      .replaceAll(RegExp(r'_+'), '_')
      .replaceAll(RegExp(r'^_|_$'), '');
  final place = safePlace.isEmpty ? 'Tour' : safePlace;
  if (record.periodStart == record.periodEnd) {
    return 'Tour_Expense_${place}_${record.periodStart}.pdf';
  }
  return 'Tour_Expense_${place}_${record.periodStart}_to_${record.periodEnd}.pdf';
}

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final t = AppTokens.of(context);
    final reports = controller.allReports;
    final tours = controller.data.tours;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 118),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Reports',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          letterSpacing: -0.9,
                        ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    reports.isEmpty
                        ? 'Generate a statement for any period'
                        : '${reports.length} statement${reports.length == 1 ? '' : 's'} on this device',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: t.muted,
                        ),
                  ),
                ],
              ),
            ),
            if (tours.isNotEmpty)
              AppIconButton(
                icon: const Icon(Icons.add_rounded, size: 22),
                tooltip: 'New statement',
                filled: true,
                onPressed: () => showReportComposer(
                  context,
                  tour: controller.activeTour ?? tours.first,
                ),
              ),
          ],
        ),
        const SizedBox(height: 18),
        if (tours.isEmpty)
          EmptyState(
            icon: Icons.picture_as_pdf_outlined,
            title: 'Nothing to report yet',
            message:
                'Create a tour and record its expenses first. Then generate a clean A4 statement with summaries, signatures and optional receipt images.',
            primaryLabel: 'Create a tour',
            onPrimary: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const TourFormScreen()),
            ),
          )
        else ...[
          _GenerateCard(
            onGenerate: () => showReportComposer(
              context,
              tour: controller.activeTour ?? tours.first,
            ),
            onExportCsv: () => exportCsvForTour(
              context,
              controller.activeTour ?? tours.first,
            ),
          ),
          Builder(
            builder: (context) {
              final selectedTour = controller.activeTour ?? tours.first;
              final receiptExpenses = selectedTour.expenses
                  .where((e) => e.receipts.isNotEmpty)
                  .toList();
              if (receiptExpenses.isEmpty) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(top: 20),
                child: _TourReceiptsSection(
                  tourLabel: selectedTour.primaryLabel,
                  expenses: receiptExpenses,
                ),
              );
            },
          ),
          const SizedBox(height: 20),
          if (reports.isEmpty)
            EmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'No statements yet',
              message:
                  'Generate a complete-tour, single-day or custom-period PDF. Every statement uses a frozen snapshot so numbers never shift while it is created.',
              primaryLabel: 'Generate first statement',
              onPrimary: () => showReportComposer(
                context,
                tour: controller.activeTour ?? tours.first,
              ),
            )
          else ...[
            const SectionHeading(
              title: 'Statement history',
              subtitle: 'Stored privately on this device',
            ),
            const SizedBox(height: 10),
            for (var index = 0; index < reports.length; index++) ...[
              _ReportCard(
                record: reports[index],
                tourLabel: controller
                        .tourById(reports[index].tourId)
                        ?.primaryLabel ??
                    'Deleted tour',
                onOpen: () => openReportPreview(context, reports[index]),
                onMenu: () => _reportMenu(context, reports[index]),
              ),
              if (index < reports.length - 1) const SizedBox(height: 9),
            ],
          ],
        ],
      ],
    );
  }

  Future<void> _reportMenu(BuildContext context, ReportRecord record) async {
    final action = await showAppSheet<String>(
      context,
      builder: (sheetContext) {
        final t = AppTokens.of(sheetContext);
        return SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SheetHandle(),
              SheetTitle(
                title: record.scopeLabel,
                subtitle: record.reportNumber,
              ),
              ListTile(
                leading: const Icon(Icons.visibility_outlined),
                title: const Text('Open preview'),
                onTap: () => Navigator.of(sheetContext).pop('open'),
              ),
              ListTile(
                leading: const Icon(Icons.share_outlined),
                title: const Text('Share PDF'),
                onTap: () => Navigator.of(sheetContext).pop('share'),
              ),
              ListTile(
                leading: const Icon(Icons.download_outlined),
                title: const Text('Save a copy'),
                onTap: () => Navigator.of(sheetContext).pop('save'),
              ),
              ListTile(
                leading: Icon(Icons.delete_outline_rounded, color: t.coral),
                title: Text(
                  'Delete statement',
                  style: TextStyle(color: t.coral),
                ),
                onTap: () => Navigator.of(sheetContext).pop('delete'),
              ),
              const SizedBox(height: 10),
            ],
          ),
        );
      },
    );
    if (!context.mounted) return;
    final controller = AppScope.read(context);
    final file = await controller.reportFile(record);
    if (!context.mounted) return;
    switch (action) {
      case 'open':
        await openReportPreview(context, record);
      case 'share':
        if (file == null) {
          showAppSnack(context, 'The PDF file is missing.', error: true);
        } else {
          await _shareFile(
            context,
            path: file.path,
            subject: 'Tour expense statement ${record.reportNumber}',
          );
        }
      case 'save':
        if (file == null) {
          showAppSnack(context, 'The PDF file is missing.', error: true);
        } else {
          final bytes = await file.readAsBytes();
          if (!context.mounted) return;
          await _saveBytes(
            context,
            bytes: bytes,
            fileName: reportExportFileName(
              controller.tourById(record.tourId),
              record,
            ),
            mimeType: 'application/pdf',
          );
        }
      case 'delete':
        await _deleteReport(context, record);
    }
  }
}

class _GenerateCard extends StatelessWidget {
  const _GenerateCard({required this.onGenerate, required this.onExportCsv});

  final VoidCallback onGenerate;
  final VoidCallback onExportCsv;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [Color(0xFF0B2039), Color(0xFF12508E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF12508E).withValues(alpha: 0.24),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.11),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  color: Color(0xFF9FF3DA),
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Build a statement',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    Text(
                      'Day-wise summary · full tour, day or period',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: Colors.white.withValues(alpha: 0.55),
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          Row(
            children: [
              Expanded(
                child: PrimaryButton(
                  label: 'Create PDF',
                  icon: Icons.picture_as_pdf_outlined,
                  compact: true,
                  onPressed: onGenerate,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Pressable(
                  onTap: onExportCsv,
                  borderRadius: 15,
                  child: Container(
                    height: 46,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.12),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.table_chart_outlined,
                          size: 17,
                          color: Colors.white.withValues(alpha: 0.8),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'CSV',
                          style: Theme.of(context)
                              .textTheme
                              .labelMedium
                              ?.copyWith(
                                color: Colors.white.withValues(alpha: 0.8),
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final item in const [
                'Day-wise',
                'Item counts',
                'Day totals',
              ]) ...[
                Icon(
                  Icons.check_rounded,
                  size: 12,
                  color: Colors.white.withValues(alpha: 0.45),
                ),
                const SizedBox(width: 3),
                Text(
                  item,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.45),
                        fontSize: 8.5,
                      ),
                ),
                const SizedBox(width: 9),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({
    required this.record,
    required this.tourLabel,
    required this.onOpen,
    required this.onMenu,
  });

  final ReportRecord record;
  final String tourLabel;
  final VoidCallback onOpen;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final negative = record.remainingPaise < 0;
    return SoftCard(
      padding: const EdgeInsets.all(14),
      onTap: onOpen,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 54,
            decoration: BoxDecoration(
              color: t.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: t.primary.withValues(alpha: 0.12)),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.picture_as_pdf_rounded,
                  size: 19,
                  color: t.primary,
                ),
                const SizedBox(height: 2),
                Text(
                  '${record.pageCount}P',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: t.primary,
                        fontSize: 8,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        tourLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              color: t.ink,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    StatusPill(
                      label: record.style == 'detailed'
                          ? '${record.scopeLabel.toUpperCase()} · DETAILED'
                          : record.scopeLabel.toUpperCase(),
                      compact: true,
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '${formatDateShort(record.periodStart)} – ${formatDateShort(record.periodEnd)} · ${dayLabel(isoDate(record.generatedAt))}',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: t.muted,
                        fontSize: 9,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  record.reportNumber,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: t.faint,
                        fontSize: 8,
                        letterSpacing: 0.2,
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                formatPaise(record.remainingPaise),
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: negative ? t.coral : t.ink,
                      fontWeight: FontWeight.w700,
                    ),
              ),
              Text(
                negative ? 'to claim' : 'balance',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: negative ? t.coral : t.faint,
                      fontSize: 8,
                    ),
              ),
            ],
          ),
          GestureDetector(
            onTap: onMenu,
            child: Padding(
              padding: const EdgeInsets.all(5),
              child: Icon(Icons.more_vert_rounded, size: 18, color: t.faint),
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> showReportComposer(
  BuildContext context, {
  Tour? tour,
}) async {
  final controller = AppScope.read(context);
  if (controller.data.tours.isEmpty) {
    showAppSnack(context, 'Create a tour first.', error: true);
    return;
  }
  final callerContext = context;
  final navigator = Navigator.of(context);
  await showAppSheet(
    context,
    builder: (_) => _ReportComposer(
      initialTour: tour ?? controller.activeTour ?? controller.data.tours.first,
      onGenerated: (record) {
        navigator.pop();
        if (callerContext.mounted) {
          openReportPreview(callerContext, record);
        }
      },
    ),
  );
}

class _ReportComposer extends StatefulWidget {
  const _ReportComposer({required this.initialTour, required this.onGenerated});

  final Tour initialTour;
  final ValueChanged<ReportRecord> onGenerated;

  @override
  State<_ReportComposer> createState() => _ReportComposerState();
}

class _ReportComposerState extends State<_ReportComposer> {
  late Tour _tour = widget.initialTour;
  String _scope = 'full';
  String _style = 'simple';
  late String _start = _tour.startDate;
  late String _end = _tour.endDate;
  bool _includeReceipts = true;
  bool _busy = false;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _includeReceipts = AppScope.readOrNull(context)
            ?.settings
            .includeReceiptsByDefault ??
        _includeReceipts;
  }

  void _setTour(Tour tour) {
    setState(() {
      _tour = tour;
      _scope = 'full';
      _start = tour.startDate;
      _end = tour.endDate;
    });
  }

  void _setScope(String scope) {
    setState(() {
      _scope = scope;
      if (scope == 'full') {
        _start = _tour.startDate;
        _end = _tour.endDate;
      } else if (scope == 'day') {
        final today = todayIso();
        _start = isWithin(today, _tour.startDate, _tour.endDate)
            ? today
            : _tour.startDate;
        _end = _start;
      } else {
        _start = _tour.startDate;
        _end = isWithin(todayIso(), _tour.startDate, _tour.endDate)
            ? todayIso()
            : _tour.endDate;
      }
    });
  }

  Future<void> _pickDate({required bool start}) async {
    final span = LedgerEngine.financialSpan(_tour);
    final picked = await showDatePicker(
      context: context,
      initialDate: parseIsoDate(start ? _start : _end),
      firstDate: parseIsoDate(span.start),
      lastDate: parseIsoDate(span.end),
      helpText: start ? 'Period start' : 'Period end',
    );
    if (picked == null) return;
    setState(() {
      if (_scope == 'day') {
        _start = isoDate(picked);
        _end = _start;
      } else if (start) {
        _start = isoDate(picked);
        if (_end.compareTo(_start) < 0) _end = _start;
      } else {
        _end = isoDate(picked);
        if (_end.compareTo(_start) < 0) _start = _end;
      }
    });
  }

  Future<bool> _ensureProfileReady() async {
    final controller = AppScope.read(context);
    if (controller.profile.isExportReady) return true;
    final nameCtrl = TextEditingController(text: controller.profile.employeeName);
    final companyCtrl = TextEditingController(text: controller.profile.companyName);
    final ready = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Profile details for PDF'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Accounts-ready statements require your name and company name.',
              style: Theme.of(dialogContext).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: nameCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Employee name'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: companyCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Company name'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty || companyCtrl.text.trim().isEmpty) {
                return;
              }
              await controller.saveProfile(
                employeeName: nameCtrl.text,
                employeeCode: controller.profile.employeeCode,
                designation: controller.profile.designation,
                department: controller.profile.department,
                companyName: companyCtrl.text,
                companyAddress: controller.profile.companyAddress,
              );
              if (dialogContext.mounted) Navigator.of(dialogContext).pop(true);
            },
            child: const Text('Save & export'),
          ),
        ],
      ),
    );
    nameCtrl.dispose();
    companyCtrl.dispose();
    return ready == true;
  }

  Future<void> _generate() async {
    if (_busy) return;
    if (_style == 'detailed' && (!await _ensureProfileReady() || !mounted)) {
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final record = await AppScope.read(context).generateReport(
        tourId: _tour.id,
        scope: _scope,
        periodStart: _start,
        periodEnd: _end,
        includeReceipts: _style == 'detailed' && _includeReceipts,
        style: _style,
      );
      if (mounted) widget.onGenerated(record);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = '$error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final controller = AppScope.read(context);
    final summary = _scope == 'full'
        ? LedgerEngine.tourSummary(_tour)
        : LedgerEngine.summarize(
            _tour,
            from: _start,
            to: _end,
          );
    final expenseCount = summary.expenseCount;
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.92,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SheetHandle(),
          const SheetTitle(
            title: 'Generate statement',
            subtitle: 'A consistent snapshot with day and category summaries.',
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                20,
                0,
                20,
                16 + MediaQuery.paddingOf(context).bottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FieldLabel('Tour'),
                  if (controller.data.tours.length == 1)
                    _TourChoice(tour: _tour, selected: true, onTap: () {})
                  else
                    DropdownButtonFormField<String>(
                      initialValue: _tour.id,
                      isExpanded: true,
                      onChanged: (value) {
                        final selected = controller.tourById(value);
                        if (selected != null) _setTour(selected);
                      },
                      items: [
                        for (final tour in controller.allTours)
                          DropdownMenuItem(
                            value: tour.id,
                            child: Text(
                              '${tour.primaryLabel} · ${tour.dateRangeLabel}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                      ],
                    ),
                  const SizedBox(height: 14),
                  FieldLabel('Scope'),
                  Row(
                    children: [
                      _ScopeChoice(
                        label: 'Full tour',
                        selected: _scope == 'full',
                        onTap: () => _setScope('full'),
                      ),
                      const SizedBox(width: 7),
                      _ScopeChoice(
                        label: 'One day',
                        selected: _scope == 'day',
                        onTap: () => _setScope('day'),
                      ),
                      const SizedBox(width: 7),
                      _ScopeChoice(
                        label: 'Period',
                        selected: _scope == 'range',
                        onTap: () => _setScope('range'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (_scope == 'day') ...[
                    FieldLabel('Statement date'),
                    _DateTile(
                      label: formatDateLong(_start),
                      onTap: () => _pickDate(start: true),
                    ),
                  ] else if (_scope == 'range') ...[
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              FieldLabel('From'),
                              _DateTile(
                                label: formatDateLong(_start),
                                onTap: () => _pickDate(start: true),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              FieldLabel('To'),
                              _DateTile(
                                label: formatDateLong(_end),
                                onTap: () => _pickDate(start: false),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ] else
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: t.canvasAlt.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(color: t.border),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.date_range_rounded, size: 17, color: t.muted),
                          const SizedBox(width: 8),
                          Text(
                            '${formatDateLong(_tour.startDate)} – ${formatDateLong(_tour.endDate)}',
                            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                  color: t.muted,
                                ),
                          ),
                          const Spacer(),
                          Text(
                            '${_tour.dayCount} days',
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                  color: t.faint,
                                ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 14),
                  FieldLabel('Report format'),
                  Row(
                    children: [
                      _ScopeChoice(
                        label: 'Simple',
                        selected: _style == 'simple',
                        onTap: () => setState(() => _style = 'simple'),
                      ),
                      const SizedBox(width: 7),
                      _ScopeChoice(
                        label: 'Detailed',
                        selected: _style == 'detailed',
                        onTap: () => setState(() => _style = 'detailed'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: t.surfaceRaised,
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: t.border),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            _previewStat('GIVEN', summary.givenPaise, t.ink),
                            _previewStat(
                              'REMAINING',
                              summary.remainingPaise,
                              summary.remainingPaise < 0 ? t.coral : t.mint,
                            ),
                            _previewStat(
                              'SPENT',
                              summary.spentPaise,
                              summary.spentPaise > 0 ? t.ink : t.muted,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(
                              Icons.receipt_long_outlined,
                              size: 13,
                              color: t.faint,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                _style == 'simple'
                                    ? '$expenseCount expense${expenseCount == 1 ? '' : 's'} · grouped by day & category with day totals'
                                    : '$expenseCount expenses · ${summary.expensesWithReceipts} with receipts'
                                          '${summary.missingReceiptCount > 0 ? ' · ${summary.missingReceiptCount} without' : ''}',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(
                                      color: t.faint,
                                      fontSize: 8.5,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (_style == 'detailed') ...[
                    const SizedBox(height: 12),
                    SoftCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.image_outlined,
                            size: 18,
                            color: _includeReceipts ? t.primary : t.faint,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Include receipt images',
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelMedium
                                      ?.copyWith(
                                        color: t.ink,
                                        fontWeight: FontWeight.w600,
                                      ),
                                ),
                                Text(
                                  _includeReceipts
                                      ? 'Appendix adds pages for every attached image.'
                                      : 'Text and tables only. No images included.',
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(
                                        color: t.muted,
                                        fontSize: 9,
                                      ),
                                ),
                              ],
                            ),
                          ),
                          ModernSwitch(
                            value: _includeReceipts,
                            onChanged: _busy
                                ? null
                                : (value) =>
                                    setState(() => _includeReceipts = value),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      _error!,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: t.coral,
                          ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  PrimaryButton(
                    label: 'Generate PDF',
                    icon: Icons.auto_awesome_rounded,
                    loading: _busy,
                    onPressed: _generate,
                  ),
                  const SizedBox(height: 6),
                  Center(
                    child: Text(
                      'The snapshot is saved in report history.',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: t.faint,
                            fontSize: 8.5,
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _previewStat(String label, int paise, Color color) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: AppTokens.of(context).faint,
                  fontSize: 7.5,
                  letterSpacing: 0.6,
                ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              formatPaise(paise),
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                    fontSize: 11.5,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TourChoice extends StatelessWidget {
  const _TourChoice({
    required this.tour,
    required this.selected,
    required this.onTap,
  });
  final Tour tour;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return SoftCard(
      padding: const EdgeInsets.all(13),
      color: selected ? t.primary.withValues(alpha: 0.06) : null,
      borderColor: selected ? t.primary.withValues(alpha: 0.3) : null,
      onTap: onTap,
      child: Row(
        children: [
          Icon(Icons.flight_takeoff_rounded, size: 19, color: t.primary),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              '${tour.primaryLabel} · ${tour.dateRangeLabel}',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: t.ink,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
          if (selected) Icon(Icons.check_circle_rounded, size: 17, color: t.primary),
        ],
      ),
    );
  }
}

class _ScopeChoice extends StatelessWidget {
  const _ScopeChoice({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Expanded(
      child: Pressable(
        onTap: onTap,
        borderRadius: 12,
        child: AnimatedContainer(
          duration: AppMotion.fast,
          padding: const EdgeInsets.symmetric(vertical: 11),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? t.primary : t.surfaceRaised,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: selected ? t.primary : t.border),
          ),
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: selected ? Colors.white : t.muted,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ),
      ),
    );
  }
}

class _DateTile extends StatelessWidget {
  const _DateTile({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Pressable(
      onTap: onTap,
      borderRadius: 13,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
        decoration: BoxDecoration(
          color: t.surfaceRaised,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: t.border),
        ),
        child: Row(
          children: [
            Icon(Icons.event_rounded, size: 16, color: t.faint),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: t.ink,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
            Icon(Icons.expand_more_rounded, size: 16, color: t.faint),
          ],
        ),
      ),
    );
  }
}

Future<void> openReportPreview(
  BuildContext context,
  ReportRecord record,
) async {
  await Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => ReportPreviewScreen(record: record)),
  );
}

class ReportPreviewScreen extends StatefulWidget {
  const ReportPreviewScreen({super.key, required this.record});
  final ReportRecord record;

  @override
  State<ReportPreviewScreen> createState() => _ReportPreviewScreenState();
}

class _ReportPreviewScreenState extends State<ReportPreviewScreen> {
  late final Future<Uint8List?> _bytes = _load();
  bool _busy = false;

  Future<Uint8List?> _load() async {
    final controller = AppScope.readOrNull(context);
    if (controller == null) return null;
    final file = await controller.reportFile(widget.record);
    if (file == null) return null;
    try {
      return await file.readAsBytes();
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final t = AppTokens.of(context);
    final record = widget.record;
    final tour = controller.tourById(record.tourId);
    final negative = record.remainingPaise < 0;
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              PageHeader(
                title: record.scopeLabel,
                subtitle: record.reportNumber,
                trailing: AppIconButton(
                  icon: const Icon(Icons.delete_outline_rounded, size: 19),
                  tooltip: 'Delete statement',
                  onPressed: _busy ? null : _delete,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: SoftCard(
                  padding: const EdgeInsets.all(13),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tour?.primaryLabel ?? 'Tour',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .labelMedium
                                  ?.copyWith(
                                    color: t.ink,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            Text(
                              '${formatDateShort(record.periodStart)} – ${formatDateShort(record.periodEnd)} · ${record.pageCount} pages',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
                                    color: t.muted,
                                    fontSize: 9,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            formatPaise(record.remainingPaise),
                            style: Theme.of(context)
                                .textTheme
                                .labelLarge
                                ?.copyWith(
                                  color: negative ? t.coral : t.ink,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          Text(
                            negative
                                ? 'excess to claim'
                                : (record.remainingPaise == 0
                                    ? 'no balance'
                                    : 'advance to return'),
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  color: negative ? t.coral : t.faint,
                                  fontSize: 8,
                                ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              if (record.style == 'detailed' && record.missingReceiptCount > 0)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline_rounded, size: 14, color: t.amber),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '${record.missingReceiptCount} expense${record.missingReceiptCount == 1 ? '' : 's'} in this period have no receipt; the PDF states this honestly.',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: t.amber,
                                fontSize: 8.5,
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
              Builder(
                builder: (context) {
                  final receiptExpenses = (tour?.expenses ?? const <Expense>[])
                      .where(
                        (e) =>
                            e.receipts.isNotEmpty &&
                            e.date.compareTo(record.periodStart) >= 0 &&
                            e.date.compareTo(record.periodEnd) <= 0,
                      )
                      .toList();
                  if (receiptExpenses.isEmpty) return const SizedBox.shrink();
                  final totalReceipts = receiptExpenses.fold<int>(
                    0,
                    (sum, e) => sum + e.receipts.length,
                  );
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: ActionChip(
                        avatar: Icon(
                          Icons.visibility_outlined,
                          size: 16,
                          color: t.primary,
                        ),
                        label: Text(
                          'View $totalReceipts receipt${totalReceipts == 1 ? '' : 's'}',
                        ),
                        onPressed: () => _showPeriodReceiptsSheet(
                          context,
                          receiptExpenses,
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),
              Expanded(
                child: FutureBuilder<Uint8List?>(
                  future: _bytes,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const CircularProgressIndicator(strokeWidth: 2.2),
                            const SizedBox(height: 12),
                            Text(
                              'Opening statement…',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      );
                    }
                    final bytes = snapshot.data;
                    if (bytes == null) {
                      return EmptyState(
                        icon: Icons.picture_as_pdf_outlined,
                        title: 'PDF file missing',
                        message:
                            'The statement record exists, but the local PDF file could not be found. Generate a new statement.',
                        primaryLabel: 'Generate again',
                        onPrimary: () => Navigator.of(context).pop(),
                      );
                    }
                    return ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(22),
                      ),
                      child: PdfPreview(
                        build: (_) async => bytes,
                        canChangePageFormat: false,
                        canChangeOrientation: false,
                        canDebug: false,
                        allowPrinting: true,
                        allowSharing: false,
                        useActions: false,
                        padding: const EdgeInsets.all(14),
                        loadingWidget: const Center(
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        onError: (context, error) => Center(
                          child: Text(
                            'Could not preview this PDF.\n$error',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              Container(
                padding: EdgeInsets.fromLTRB(
                  16,
                  10,
                  16,
                  10 + MediaQuery.paddingOf(context).bottom * 0.5,
                ),
                decoration: BoxDecoration(
                  color: t.surface.withValues(alpha: 0.97),
                  border: Border(top: BorderSide(color: t.border)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: PrimaryButton(
                        label: 'Share',
                        icon: Icons.share_outlined,
                        compact: true,
                        onPressed: _busy ? null : _share,
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: PrimaryButton(
                        label: 'Save copy',
                        icon: Icons.download_outlined,
                        variant: ButtonVariant.tonal,
                        compact: true,
                        onPressed: _busy ? null : _save,
                      ),
                    ),
                    const SizedBox(width: 9),
                    AppIconButton(
                      icon: const Icon(Icons.print_outlined, size: 20),
                      tooltip: 'Print',
                      onPressed: _busy ? null : _print,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _share() async {
    setState(() => _busy = true);
    try {
      final controller = AppScope.read(context);
      final file = await controller.reportFile(widget.record);
      if (!mounted) return;
      if (file == null) {
        showAppSnack(context, 'The PDF file is missing.', error: true);
        return;
      }
      await _shareFile(
        context,
        path: file.path,
        subject: 'Tour expense statement ${widget.record.reportNumber}',
        text: 'Expense statement for ${formatDateLong(widget.record.periodStart)} – ${formatDateLong(widget.record.periodEnd)}.',
      );
    } catch (error) {
      if (mounted) showAppSnack(context, '$error', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      final bytes = await _bytes;
      if (!mounted) return;
      if (bytes == null) {
        showAppSnack(context, 'The PDF file is missing.', error: true);
        return;
      }
      await _saveBytes(
        context,
        bytes: bytes,
        fileName: reportExportFileName(
          AppScope.read(context).tourById(widget.record.tourId),
          widget.record,
        ),
        mimeType: 'application/pdf',
      );
    } catch (error) {
      if (mounted) showAppSnack(context, '$error', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _print() async {
    final bytes = await _bytes;
    if (!mounted || bytes == null) return;
    try {
      await Printing.layoutPdf(
        onLayout: (_) async => bytes,
        name: widget.record.reportNumber,
      );
    } catch (error) {
      if (mounted) showAppSnack(context, 'Printing failed: $error', error: true);
    }
  }

  Future<void> _delete() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete this statement?',
      message:
          '${widget.record.reportNumber}\n\nThe saved PDF and its history entry will be removed. You can generate it again from the tour.',
      confirmLabel: 'Delete',
      destructive: true,
      icon: Icons.delete_outline_rounded,
    );
    if (!confirmed || !mounted) return;
    setState(() => _busy = true);
    final navigator = Navigator.of(context);
    await AppScope.read(context).deleteReport(widget.record);
    navigator.pop();
  }
}

Future<void> _deleteReport(
  BuildContext context,
  ReportRecord record,
) async {
  final confirmed = await showConfirmDialog(
    context,
    title: 'Delete this statement?',
    message:
        '${record.reportNumber}\n\nThe saved PDF and history entry will be removed.',
    confirmLabel: 'Delete',
    destructive: true,
    icon: Icons.delete_outline_rounded,
  );
  if (!confirmed || !context.mounted) return;
  await AppScope.read(context).deleteReport(record);
  if (!context.mounted) return;
  showAppSnack(context, 'Statement deleted.');
}

Future<void> exportCsvForTour(BuildContext context, Tour tour) async {
  final controller = AppScope.read(context);
  final span = LedgerEngine.financialSpan(tour);
  try {
    final file = await controller.exportCsv(
      tour.id,
      periodStart: span.start,
      periodEnd: span.end,
    );
    if (!context.mounted) return;
    final sizeLabel =
        '${(await file.length() / 1024).toStringAsFixed(1)} KB';
    if (!context.mounted) return;
    final action = await showAppSheet<String>(
      context,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SheetHandle(),
            SheetTitle(
              title: 'CSV export ready',
              subtitle: '${tour.primaryLabel} · day-wise summary',
            ),
            ListTile(
              leading: const Icon(Icons.share_outlined),
              title: const Text('Share CSV'),
              subtitle: Text(
                sizeLabel,
                style: const TextStyle(fontSize: 11),
              ),
              onTap: () => Navigator.of(sheetContext).pop('share'),
            ),
            ListTile(
              leading: const Icon(Icons.download_outlined),
              title: const Text('Save CSV copy'),
              onTap: () => Navigator.of(sheetContext).pop('save'),
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
    if (!context.mounted) return;
    if (action == 'share') {
      await _shareFile(
        context,
        path: file.path,
        subject: 'Tour expenses CSV · ${tour.primaryLabel}',
        text: 'Expense data for ${tour.dateRangeLabel}.',
      );
    } else if (action == 'save') {
      final bytes = await file.readAsBytes();
      if (!context.mounted) return;
      await _saveBytes(
        context,
        bytes: bytes,
        fileName:
            'tour-expenses-${tour.primaryLabel.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '-')}.csv',
        mimeType: 'text/csv',
      );
    }
  } catch (error) {
    if (context.mounted) showAppSnack(context, '$error', error: true);
  }
}

Future<void> _shareFile(
  BuildContext context, {
  required String path,
  required String subject,
  String? text,
}) async {
  try {
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(path)],
        subject: subject,
        text: text,
      ),
    );
  } catch (error) {
    if (context.mounted) {
      showAppSnack(context, 'Sharing failed: $error', error: true);
    }
  }
}

Future<void> _saveBytes(
  BuildContext context, {
  required Uint8List bytes,
  required String fileName,
  required String mimeType,
}) async {
  try {
    final result = await FilePicker.saveFile(
      fileName: fileName,
      bytes: bytes,
      mimeType: mimeType,
      dialogTitle: 'Save $fileName',
    );
    if (!context.mounted) return;
    if (result != null) {
      showAppSnack(context, 'Saved $fileName');
    }
  } catch (error) {
    if (!context.mounted) return;
    showAppSnack(context, 'Could not save the file: $error', error: true);
  }
}

class _TourReceiptsSection extends StatelessWidget {
  const _TourReceiptsSection({
    required this.tourLabel,
    required this.expenses,
  });

  final String tourLabel;
  final List<Expense> expenses;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeading(
          title: 'Attached receipts',
          subtitle: '$tourLabel · ${expenses.length} expense${expenses.length == 1 ? '' : 's'} with photo',
        ),
        const SizedBox(height: 10),
        for (var i = 0; i < expenses.length; i++) ...[
          _ReceiptExpenseRow(expense: expenses[i]),
          if (i < expenses.length - 1) const SizedBox(height: 9),
        ],
      ],
    );
  }
}

class _ReceiptExpenseRow extends StatelessWidget {
  const _ReceiptExpenseRow({required this.expense});

  final Expense expense;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final title = expense.description.trim().isNotEmpty
        ? expense.description.trim()
        : expense.category.label;
    return SoftCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      child: Row(
        children: [
          StoredReceiptImage(
            relativePath: expense.receipts.first.relativePath,
            width: 42,
            height: 42,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 2),
                Text(
                  '${formatDateShort(expense.date)} · ${formatPaise(expense.amountPaise)} · ${expense.receiptLabel}',
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: t.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: () => _openExpenseReceipts(context, expense),
            icon: const Icon(Icons.visibility_outlined, size: 16),
            label: const Text('View'),
            style: OutlinedButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _openExpenseReceipts(
  BuildContext context,
  Expense expense,
) async {
  if (expense.receipts.isEmpty) return;
  if (expense.receipts.length == 1) {
    await openReceiptViewer(context, expense.receipts.first.relativePath);
    return;
  }
  await _showPeriodReceiptsSheet(context, [expense]);
}

Future<void> _showPeriodReceiptsSheet(
  BuildContext context,
  List<Expense> expenses,
) async {
  await showAppSheet<void>(
    context,
    builder: (sheetContext) {
      return SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SheetHandle(),
              const SheetTitle(
                title: 'Attached receipts',
                subtitle: 'Tap View to inspect full receipt photo',
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final expense in expenses)
                      for (var i = 0; i < expense.receipts.length; i++)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: StoredReceiptImage(
                            relativePath: expense.receipts[i].relativePath,
                            width: 44,
                            height: 44,
                          ),
                          title: Text(
                            expense.description.trim().isNotEmpty
                                ? expense.description.trim()
                                : expense.category.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            '${formatDateShort(expense.date)} · ${formatPaise(expense.amountPaise)}'
                            '${expense.receipts.length > 1 ? ' · Photo ${i + 1}' : ''}',
                          ),
                          trailing: OutlinedButton.icon(
                            onPressed: () {
                              Navigator.of(sheetContext).pop();
                              openReceiptViewer(
                                context,
                                expense.receipts[i].relativePath,
                              );
                            },
                            icon: const Icon(Icons.visibility_outlined, size: 16),
                            label: const Text('View'),
                            style: OutlinedButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                            ),
                          ),
                        ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
