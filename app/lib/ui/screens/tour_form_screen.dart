import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/dates.dart';
import '../../core/money.dart';
import '../../models.dart';
import '../../theme/app_theme.dart';
import '../widgets/common.dart';

class TourFormScreen extends StatefulWidget {
  const TourFormScreen({super.key, this.tourId});
  final String? tourId;

  @override
  State<TourFormScreen> createState() => _TourFormScreenState();
}

class _TourFormScreenState extends State<TourFormScreen> {
  final _title = TextEditingController();
  final _destination = TextEditingController();
  final _purpose = TextEditingController();
  final _projectRef = TextEditingController();
  final _notes = TextEditingController();
  final _dailyBudget = TextEditingController();
  final _initialAdvance = TextEditingController();
  final _advanceRef = TextEditingController();
  final _advanceNote = TextEditingController();
  late String _start = todayIso();
  late String _end = isoDate(addDays(DateTime.now(), 2));
  late String _advanceDate = todayIso();
  PaymentMethod _advanceMethod = PaymentMethod.bankTransfer;
  bool _saving = false;
  String? _error;
  Tour? _existing;

  bool get _editing => widget.tourId != null;

  @override
  void initState() {
    super.initState();
    final controller = AppScope.readOrNull(context);
    if (controller != null) {
      _advanceMethod = controller.settings.defaultPaymentMethod;
    }
    final tour = widget.tourId == null
        ? null
        : controller?.tourById(widget.tourId!);
    _existing = tour;
    if (tour != null) {
      _title.text = tour.title;
      _destination.text = tour.destination;
      _purpose.text = tour.purpose;
      _projectRef.text = tour.projectRef;
      _notes.text = tour.notes;
      if (tour.dailyBudgetPaise != null) {
        _dailyBudget.text = formatPaise(
          tour.dailyBudgetPaise!,
          symbol: false,
        ).replaceAll(',', '');
      }
      _start = tour.startDate;
      _end = tour.endDate;
    }
  }

  @override
  void dispose() {
    for (final controller in [
      _title,
      _destination,
      _purpose,
      _projectRef,
      _notes,
      _dailyBudget,
      _initialAdvance,
      _advanceRef,
      _advanceNote,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _extendEndDate(int days) {
    setState(() {
      _end = isoDate(addDays(parseIsoDate(_end), days));
    });
  }

  Future<void> _pickDate({required bool isStart}) async {
    final initial = parseIsoDate(isStart ? _start : _end);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: isStart ? 'Tour start date' : 'Tour end date',
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _start = isoDate(picked);
        if (_end.compareTo(_start) < 0) _end = _start;
      } else {
        _end = isoDate(picked);
        if (_end.compareTo(_start) < 0) _start = _end;
      }
    });
  }

  int? _parseBudget() {
    if (_dailyBudget.text.trim().isEmpty) return null;
    try {
      return parseMoneyToPaise(_dailyBudget.text);
    } on MoneyParseException {
      return null;
    }
  }

  Future<void> _pickAdvanceDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: parseIsoDate(_advanceDate),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'Advance received date',
    );
    if (picked != null) {
      setState(() => _advanceDate = isoDate(picked));
    }
  }

  String? _dateConflict(Tour? tour) {
    if (tour == null) return null;
    final badDates = <String>{};
    for (final expense in tour.expenses) {
      if (!isWithin(expense.date, _start, _end)) {
        badDates.add(formatDateLong(expense.date));
      }
    }
    if (badDates.isNotEmpty) {
      return 'Expenses exist outside these dates (${badDates.take(3).join(', ')}). Move or edit those expenses first.';
    }
    return null;
  }

  Future<void> _save() async {
    if (_saving) return;
    if (_title.text.trim().isEmpty) {
      setState(() => _error = 'Add a tour title.');
      return;
    }
    if (_end.compareTo(_start) < 0) {
      setState(() => _error = 'The end date cannot be before the start date.');
      return;
    }
    final conflict = _dateConflict(_existing);
    if (conflict != null) {
      setState(() => _error = conflict);
      return;
    }
    if (_dailyBudget.text.trim().isNotEmpty && _parseBudget() == null) {
      setState(() => _error = 'Daily budget must be a positive amount.');
      return;
    }
    int? initialAdvancePaise;
    if (!_editing && _initialAdvance.text.trim().isNotEmpty) {
      try {
        initialAdvancePaise = parseMoneyToPaise(_initialAdvance.text);
      } on MoneyParseException catch (error) {
        setState(() => _error = 'Initial advance: ${error.message}');
        return;
      }
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final controller = AppScope.read(context);
    try {
      if (_editing) {
        final tour = _existing!;
        tour
          ..title = _title.text.trim()
          ..destination = _destination.text.trim()
          ..purpose = _purpose.text.trim()
          ..projectRef = _projectRef.text.trim()
          ..notes = _notes.text.trim()
          ..dailyBudgetPaise = _parseBudget()
          ..startDate = _start
          ..endDate = _end;
        await controller.saveTour(tour);
      } else {
        final tour = await controller.createTour(
          title: _title.text,
          destination: _destination.text,
          purpose: _purpose.text,
          startDate: _start,
          endDate: _end,
          projectRef: _projectRef.text,
          notes: _notes.text,
          dailyBudgetPaise: _parseBudget(),
          initialAdvancePaise: initialAdvancePaise,
          initialAdvanceDate: _advanceDate,
          initialAdvanceMethod: _advanceMethod,
          initialAdvanceReference: _advanceRef.text,
          initialAdvanceNote: _advanceNote.text,
        );
        await controller.setActiveTour(tour.id);
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = '$error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              PageHeader(
                title: _editing ? 'Edit tour' : 'New tour',
                subtitle: _editing ? 'Update the trip details' : 'Set up the trip',
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF0B2039), Color(0xFF12508E)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: const Icon(
                              Icons.flight_takeoff_rounded,
                              color: Colors.white,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 13),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'ONE TOUR, ONE LEDGER',
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(
                                        color: Colors.white.withValues(alpha: 0.55),
                                        letterSpacing: 1,
                                        fontSize: 9,
                                      ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'Advances, expenses and refunds stay isolated to this trip.',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color: Colors.white.withValues(alpha: 0.8),
                                        height: 1.4,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    SoftCard(
                      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Trip',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 14),
                          FieldLabel('Tour title'),
                          TextField(
                            controller: _title,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(
                              hintText: 'e.g. Pune client visit',
                            ),
                          ),
                          const SizedBox(height: 13),
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    FieldLabel('Destination'),
                                    TextField(
                                      controller: _destination,
                                      textCapitalization:
                                          TextCapitalization.words,
                                      decoration: const InputDecoration(
                                        hintText: 'City / site',
                                        prefixIcon: Icon(
                                          Icons.place_outlined,
                                          size: 19,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    FieldLabel(
                                      'Project ref',
                                      optional: true,
                                    ),
                                    TextField(
                                      controller: _projectRef,
                                      textCapitalization:
                                          TextCapitalization.characters,
                                      decoration: const InputDecoration(
                                        hintText: 'PRJ / WO no.',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 13),
                          FieldLabel('Purpose', optional: true),
                          TextField(
                            controller: _purpose,
                            maxLines: 2,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: const InputDecoration(
                              hintText: 'Why are you travelling?',
                            ),
                          ),
                          const SizedBox(height: 13),
                          FieldLabel('Trip description', optional: true),
                          TextField(
                            controller: _notes,
                            maxLines: 3,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: const InputDecoration(
                              hintText: 'Summary or notes to show on PDF reports',
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    SoftCard(
                      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'Dates',
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                              const Spacer(),
                              StatusPill(
                                label: '${inclusiveDays(_start, _end)} day${inclusiveDays(_start, _end) == 1 ? '' : 's'}',
                                compact: true,
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: _DateField(
                                  label: 'Start',
                                  value: _start,
                                  onTap: () => _pickDate(isStart: true),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 8),
                                child: Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 16,
                                  color: t.faint,
                                ),
                              ),
                              Expanded(
                                child: _DateField(
                                  label: 'End',
                                  value: _end,
                                  onTap: () => _pickDate(isStart: false),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                'Extend:',
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(color: t.faint),
                              ),
                              for (final days in [1, 3, 7])
                                ActionChip(
                                  label: Text('+$days day${days == 1 ? '' : 's'}'),
                                  onPressed: () => _extendEndDate(days),
                                  visualDensity: VisualDensity.compact,
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'You can extend the end date anytime later if your stay changes.',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: t.faint),
                          ),
                        ],
                      ),
                    ),
                    if (!_editing) ...[
                      const SizedBox(height: 12),
                      SoftCard(
                        padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  'Initial company advance',
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                                const Spacer(),
                                Text(
                                  'Optional',
                                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                        color: t.faint,
                                      ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            FieldLabel('Advance amount', optional: true),
                            TextField(
                              controller: _initialAdvance,
                              keyboardType: const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration: const InputDecoration(
                                hintText: 'e.g. 5000.00',
                                prefixText: '₹ ',
                                helperText:
                                    'Leave blank if no advance was received yet. Pre-tour dates are supported.',
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: _DateField(
                                    label: 'Received date',
                                    value: _advanceDate,
                                    onTap: _pickAdvanceDate,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      FieldLabel('Method'),
                                      DropdownButtonFormField<PaymentMethod>(
                                        initialValue: _advanceMethod,
                                        isExpanded: true,
                                        onChanged: (value) {
                                          if (value != null) {
                                            setState(() => _advanceMethod = value);
                                          }
                                        },
                                        items: [
                                          for (final m in PaymentMethod.values)
                                            DropdownMenuItem(
                                              value: m,
                                              child: Text(
                                                m.label,
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .bodySmall,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            FieldLabel('Reference / note', optional: true),
                            TextField(
                              controller: _advanceRef,
                              textCapitalization: TextCapitalization.characters,
                              decoration: const InputDecoration(
                                hintText: 'NEFT / voucher / note',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    SoftCard(
                      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Optional',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 14),
                          FieldLabel('Daily budget', optional: true),
                          TextField(
                            controller: _dailyBudget,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: const InputDecoration(
                              hintText: 'e.g. 1500.00',
                              prefixText: '₹ ',
                              helperText:
                                  'Used for a friendly pace indicator only. It never changes balances.',
                            ),
                          ),
                          const SizedBox(height: 13),
                          FieldLabel('Notes', optional: true),
                          TextField(
                            controller: _notes,
                            maxLines: 3,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: const InputDecoration(
                              hintText: 'Internal notes about this tour',
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          color: t.coralSoft,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: t.coral.withValues(alpha: 0.2),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.error_outline_rounded,
                              size: 18,
                              color: t.coral,
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Text(
                                _error!,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(color: t.coral),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Container(
                padding: EdgeInsets.fromLTRB(
                  16,
                  10,
                  16,
                  12 + MediaQuery.paddingOf(context).bottom * 0.4,
                ),
                decoration: BoxDecoration(
                  color: t.surface.withValues(alpha: 0.96),
                  border: Border(top: BorderSide(color: t.border)),
                ),
                child: PrimaryButton(
                  label: _editing ? 'Save tour' : 'Create tour',
                  icon: Icons.check_rounded,
                  loading: _saving,
                  onPressed: _save,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Pressable(
      onTap: onTap,
      borderRadius: 14,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: t.surfaceRaised,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: t.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: t.faint,
                    fontSize: 9,
                  ),
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                Expanded(
                  child: Text(
                    formatDateLong(value),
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
          ],
        ),
      ),
    );
  }
}
