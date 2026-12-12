import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/dates.dart';
import '../../core/ledger.dart';
import '../../core/money.dart';
import '../../models.dart';
import '../../theme/app_theme.dart';
import '../widgets/category_bits.dart';
import '../widgets/common.dart';
import '../widgets/quick_add_sheet.dart';
import 'expense_detail_screen.dart';
import 'expense_form_screen.dart';
import 'tour_form_screen.dart';
import 'tours_screen.dart';

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  final _search = TextEditingController();
  ExpenseCategory? _categoryFilter;
  String? _rangeStart;
  String? _rangeEnd;
  String? _lastTourId;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _syncTourChange(Tour? tour) {
    if (tour?.id == _lastTourId) return;
    _lastTourId = tour?.id;
    _categoryFilter = null;
    _rangeStart = null;
    _rangeEnd = null;
    _search.clear();
  }

  bool get _hasFilters =>
      _search.text.trim().isNotEmpty ||
      _categoryFilter != null ||
      _rangeStart != null ||
      _rangeEnd != null;

  void _clearFilters() {
    setState(() {
      _search.clear();
      _categoryFilter = null;
      _rangeStart = null;
      _rangeEnd = null;
    });
  }

  Future<void> _pickDateRange(Tour tour) async {
    final first = parseIsoDate(tour.startDate);
    final last = parseIsoDate(tour.endDate);
    final initialStart = _rangeStart != null
        ? parseIsoDate(_rangeStart!)
        : first;
    final initialEnd = _rangeEnd != null ? parseIsoDate(_rangeEnd!) : last;
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(first.year - 1),
      lastDate: DateTime(last.year + 1),
      initialDateRange: DateTimeRange(
        start: initialStart.isBefore(first) ? first : initialStart,
        end: initialEnd.isAfter(last) ? last : initialEnd,
      ),
      helpText: 'Filter expense dates',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _rangeStart = isoDate(picked.start);
      _rangeEnd = isoDate(picked.end);
    });
  }

  Future<void> _openTourPicker(Tour? current) async {
    final controller = AppScope.read(context);
    final picked = await showAppSheet<String>(
      context,
      builder: (sheetContext) {
        final t = AppTokens.of(sheetContext);
        return SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SheetHandle(),
              const SheetTitle(
                title: 'Select tour',
                subtitle: 'Each tour keeps its own expenses and balances.',
              ),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.45,
                ),
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final item in controller.allTours)
                      ListTile(
                        onTap: () => Navigator.of(sheetContext).pop(item.id),
                        leading: BlueIconTile(
                          icon: item.isActive
                              ? Icons.flight_takeoff_rounded
                              : Icons.luggage_outlined,
                          size: 40,
                          prominent: item.id == current?.id,
                        ),
                        title: Text(
                          item.primaryLabel,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          '${item.title} · ${item.dateRangeLabel}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: item.id == current?.id
                            ? Icon(
                                Icons.check_circle_rounded,
                                color: t.mint,
                                size: 20,
                              )
                            : null,
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            Navigator.of(sheetContext).pop('__manage__'),
                        icon: const Icon(Icons.luggage_outlined, size: 18),
                        label: const Text('All tours'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            Navigator.of(sheetContext).pop('__new__'),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('New tour'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
    if (!mounted || picked == null) return;
    if (picked == '__manage__') {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => Scaffold(
            body: const AppBackground(
              child: SafeArea(bottom: false, child: ToursScreen()),
            ),
          ),
        ),
      );
    } else if (picked == '__new__') {
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const TourFormScreen()),
      );
    } else {
      await controller.setActiveTour(picked);
    }
  }

  Future<void> _showRepeatYesterday(Tour tour) async {
    final controller = AppScope.read(context);
    final targetDate = controller.defaultExpenseDate(tour);
    final yesterday = isoDate(addDays(parseIsoDate(targetDate), -1));
    final candidates = tour.expenses
        .where((expense) => expense.date == yesterday)
        .toList();
    final sourceItems = candidates.isNotEmpty
        ? candidates
        : tour.expenses.take(5).toList();
    if (sourceItems.isEmpty) {
      showAppSnack(context, 'Record an expense first before repeating.');
      return;
    }
    final sourceLabel = candidates.isNotEmpty
        ? 'From ${formatDateMedium(yesterday)}'
        : 'Recent items to copy';

    final selectedIds = <String>{for (final e in sourceItems) e.id};
    final confirmed = await showAppSheet<bool>(
      context,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setModalState) {
          final t = AppTokens.of(sheetContext);
          return SafeArea(
            top: false,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.8,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SheetHandle(),
                  SheetTitle(
                    title: 'Repeat expenses to ${dayLabel(targetDate)}',
                    subtitle: '$sourceLabel · creates new records without receipts',
                  ),
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      children: [
                        for (final item in sourceItems)
                          CheckboxListTile(
                            value: selectedIds.contains(item.id),
                            onChanged: (checked) {
                              setModalState(() {
                                if (checked == true) {
                                  selectedIds.add(item.id);
                                } else {
                                  selectedIds.remove(item.id);
                                }
                              });
                            },
                            secondary: CategoryOrb(
                              category: item.category,
                              size: 36,
                            ),
                            title: Text(
                              item.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              '${item.category.label} · ${formatPaise(item.amountPaise)}',
                              style: TextStyle(color: t.muted, fontSize: 12),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    child: PrimaryButton(
                      label:
                          'Copy ${selectedIds.length} item${selectedIds.length == 1 ? '' : 's'} to ${formatDateShort(targetDate)}',
                      icon: Icons.content_copy_rounded,
                      onPressed: selectedIds.isEmpty
                          ? null
                          : () => Navigator.of(sheetContext).pop(true),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    if (confirmed != true || !mounted) return;
    final items = sourceItems
        .where((item) => selectedIds.contains(item.id))
        .toList();
    try {
      final added = await controller.repeatExpensesToDate(
        tourId: tour.id,
        items: items,
        targetDate: targetDate,
      );
      if (!mounted) return;
      showAppSnack(
        context,
        'Added ${added.length} expense${added.length == 1 ? '' : 's'} for ${formatDateShort(targetDate)}.',
      );
    } catch (error) {
      if (!mounted) return;
      showAppSnack(context, '$error', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final t = AppTokens.of(context);
    final tour = controller.activeTour;
    _syncTourChange(tour);

    if (tour == null) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 118),
        children: [
          Text(
            'Expenses',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              letterSpacing: -0.8,
            ),
          ),
          const SizedBox(height: 24),
          EmptyState(
            icon: Icons.receipt_long_outlined,
            title: 'No tour created',
            message:
                'Create a tour first so expenses, receipts and advances stay isolated per trip.',
            primaryLabel: 'Create a tour',
            onPrimary: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const TourFormScreen()),
            ),
          ),
        ],
      );
    }

    final summary = LedgerEngine.tourSummary(tour);
    final query = _search.text.trim().toLowerCase();
    final filtered = tour.expenses.where((expense) {
      if (_categoryFilter != null && expense.category != _categoryFilter) {
        return false;
      }
      if (_rangeStart != null && expense.date.compareTo(_rangeStart!) < 0) {
        return false;
      }
      if (_rangeEnd != null && expense.date.compareTo(_rangeEnd!) > 0) {
        return false;
      }
      if (query.isEmpty) return true;
      return expense.title.toLowerCase().contains(query) ||
          expense.category.label.toLowerCase().contains(query) ||
          expense.merchant.toLowerCase().contains(query) ||
          expense.billRef.toLowerCase().contains(query) ||
          expense.notes.toLowerCase().contains(query) ||
          expense.conveyanceLabel.toLowerCase().contains(query);
    }).toList();

    filtered.sort((a, b) {
      final date = b.date.compareTo(a.date);
      if (date != 0) return date;
      final time = b.time.compareTo(a.time);
      if (time != 0) return time;
      return b.createdAt.compareTo(a.createdAt);
    });

    final grouped = <String, List<Expense>>{};
    for (final expense in filtered) {
      grouped.putIfAbsent(expense.date, () => []).add(expense);
    }
    final orderedDates = grouped.keys.toList()..sort((a, b) => b.compareTo(a));

    final filteredGross = filtered.fold<int>(
      0,
      (sum, item) => sum + item.amountPaise,
    );
    final filteredRefunds = filtered.fold<int>(
      0,
      (sum, item) => sum + item.refundedPaise,
    );
    final filteredNet = filteredGross - filteredRefunds;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 120),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Expenses',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      letterSpacing: -0.9,
                    ),
                  ),
                  const SizedBox(height: 2),
                  GestureDetector(
                    onTap: () => _openTourPicker(tour),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            '${tour.primaryLabel} · ${tour.dateRangeLabel}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: t.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ),
                        const SizedBox(width: 2),
                        Icon(
                          Icons.expand_more_rounded,
                          size: 16,
                          color: t.primary,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (tour.expenses.isNotEmpty) ...[
              AppIconButton(
                icon: const Icon(Icons.repeat_rounded, size: 19),
                tooltip: 'Repeat yesterday',
                onPressed: () => _showRepeatYesterday(tour),
              ),
              const SizedBox(width: 8),
            ],
            AppIconButton(
              icon: const Icon(Icons.edit_note_rounded, size: 21),
              tooltip: 'Full manual expense form',
              filled: true,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ExpenseFormScreen(
                    tourId: tour.id,
                    initialDate: controller.defaultExpenseDate(tour),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        SoftCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          color: t.glassTint,
          child: Row(
            children: [
              BlueIconTile(
                icon: Icons.account_balance_wallet_rounded,
                size: 32,
                prominent: false,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Full-tour balance (unaffected by filters)',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: t.muted,
                        fontSize: 9.5,
                      ),
                    ),
                    Text(
                      'Given ${formatPaise(summary.givenPaise)} · Spent ${formatPaise(summary.spentPaise)}',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: t.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                formatPaise(summary.remainingPaise),
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: summary.remainingPaise < 0 ? t.coral : t.mint,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _search,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'Search food, merchant, route, bill no…',
            prefixIcon: const Icon(Icons.search_rounded, size: 20),
            suffixIcon: _search.text.isEmpty
                ? null
                : IconButton(
                    onPressed: () {
                      _search.clear();
                      setState(() {});
                    },
                    icon: const Icon(Icons.close_rounded, size: 18),
                  ),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 36,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _FilterChipPill(
                label: _rangeStart == null
                    ? 'All dates'
                    : _rangeStart == _rangeEnd
                    ? formatDateShort(_rangeStart!)
                    : '${formatDateShort(_rangeStart!)} – ${formatDateShort(_rangeEnd!)}',
                icon: Icons.date_range_rounded,
                selected: _rangeStart != null,
                onTap: () => _pickDateRange(tour),
              ),
              const SizedBox(width: 6),
              _FilterChipPill(
                label: 'Today',
                selected:
                    _rangeStart == todayIso() && _rangeEnd == todayIso(),
                onTap: () => setState(() {
                  final today = todayIso();
                  if (_rangeStart == today && _rangeEnd == today) {
                    _rangeStart = null;
                    _rangeEnd = null;
                  } else {
                    _rangeStart = today;
                    _rangeEnd = today;
                  }
                }),
              ),
              for (final date in datesBetween(tour.startDate, tour.endDate)) ...[
                const SizedBox(width: 6),
                _FilterChipPill(
                  label: formatDateShort(date),
                  selected: _rangeStart == date && _rangeEnd == date,
                  onTap: () => setState(() {
                    if (_rangeStart == date && _rangeEnd == date) {
                      _rangeStart = null;
                      _rangeEnd = null;
                    } else {
                      _rangeStart = date;
                      _rangeEnd = date;
                    }
                  }),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 34,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _FilterChipPill(
                label: 'All categories',
                selected: _categoryFilter == null,
                onTap: () => setState(() => _categoryFilter = null),
              ),
              for (final category in ExpenseCategory.values) ...[
                const SizedBox(width: 6),
                _FilterChipPill(
                  label: category.label,
                  icon: categoryIcon(category),
                  selected: _categoryFilter == category,
                  onTap: () => setState(() {
                    _categoryFilter =
                        _categoryFilter == category ? null : category;
                  }),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (tour.expenses.isEmpty)
          EmptyState(
            icon: Icons.receipt_long_outlined,
            title: 'No expenses recorded',
            message:
                'Tap Quick add for water, snacks, lunch or travel, or use the manual form for full bill and route details.',
            primaryLabel: 'Quick add expense',
            onPrimary: () => quickAddAndFeedback(context, tour: tour),
            secondaryLabel: 'Manual add form',
            onSecondary: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ExpenseFormScreen(
                  tourId: tour.id,
                  initialDate: controller.defaultExpenseDate(tour),
                ),
              ),
            ),
          )
        else if (filtered.isEmpty)
          EmptyState(
            icon: Icons.filter_list_off_rounded,
            title: 'No results for the selected filter',
            message:
                'Try clearing the search query, category filter, or date range.',
            primaryLabel: 'Clear filters',
            onPrimary: _clearFilters,
          )
        else ...[
          SoftCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            color: _hasFilters ? t.primary.withValues(alpha: 0.08) : null,
            borderColor: _hasFilters
                ? t.primary.withValues(alpha: 0.25)
                : null,
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _hasFilters
                            ? 'Filtered subtotal (${filtered.length} of ${tour.expenses.length})'
                            : 'All expenses (${filtered.length})',
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: _hasFilters ? t.primary : t.ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Gross ${formatPaise(filteredGross)}'
                        '${filteredRefunds > 0 ? ' · Refunds -${formatPaise(filteredRefunds)}' : ''}',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: t.muted,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  formatPaise(filteredNet),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: t.ink,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (_hasFilters) ...[
                  const SizedBox(width: 6),
                  IconButton(
                    tooltip: 'Clear filters',
                    onPressed: _clearFilters,
                    icon: const Icon(Icons.close_rounded, size: 18),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < orderedDates.length; i++) ...[
            _DateGroupCard(
              tour: tour,
              date: orderedDates[i],
              expenses: grouped[orderedDates[i]]!,
            ),
            if (i < orderedDates.length - 1) const SizedBox(height: 10),
          ],
        ],
      ],
    );
  }
}

class _DateGroupCard extends StatelessWidget {
  const _DateGroupCard({
    required this.tour,
    required this.date,
    required this.expenses,
  });

  final Tour tour;
  final String date;
  final List<Expense> expenses;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final dayGross = expenses.fold<int>(0, (sum, e) => sum + e.amountPaise);
    final dayRefunds = expenses.fold<int>(0, (sum, e) => sum + e.refundedPaise);
    final dayNet = dayGross - dayRefunds;
    return SoftCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(14, 11, 10, 11),
            decoration: BoxDecoration(
              color: t.glassTint,
              border: Border(bottom: BorderSide(color: t.border)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${dayLabel(date)} · ${formatDateLong(date)}',
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: t.ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${expenses.length} item${expenses.length == 1 ? '' : 's'}'
                        '${dayRefunds > 0 ? ' · Refunds -${formatPaise(dayRefunds)}' : ''}',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: t.muted,
                          fontSize: 9.5,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  formatPaise(dayNet),
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: t.ink,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: 6),
                GestureDetector(
                  onTap: () => quickAddAndFeedback(
                    context,
                    tour: tour,
                    date: date,
                  ),
                  child: BlueIconTile(
                    icon: Icons.add_rounded,
                    size: 28,
                    prominent: true,
                  ),
                ),
              ],
            ),
          ),
          for (var index = 0; index < expenses.length; index++) ...[
            _ExpenseRow(tour: tour, expense: expenses[index]),
            if (index < expenses.length - 1)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Divider(color: t.border, height: 1),
              ),
          ],
        ],
      ),
    );
  }
}

class _ExpenseRow extends StatelessWidget {
  const _ExpenseRow({required this.tour, required this.expense});

  final Tour tour;
  final Expense expense;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final net = expense.amountPaise - expense.refundedPaise;
    return Pressable(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ExpenseDetailScreen(
            tourId: tour.id,
            expenseId: expense.id,
          ),
        ),
      ),
      borderRadius: 12,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            CategoryOrb(category: expense.category, size: 38),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    expense.particularsSummary,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: t.ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Text(
                        '${expense.category.label} · ${expense.paymentMethod.label}',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: t.faint,
                          fontSize: 9,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        expense.receipts.isEmpty
                            ? Icons.warning_amber_rounded
                            : Icons.attach_file_rounded,
                        size: 11,
                        color: expense.receipts.isEmpty ? t.amber : t.mint,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        expense.receipts.isEmpty
                            ? 'No receipt'
                            : '${expense.receipts.length}',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: expense.receipts.isEmpty ? t.amber : t.mint,
                          fontSize: 9,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  formatPaise(net),
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: t.ink,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (expense.refundedPaise > 0)
                  Text(
                    '−${formatPaise(expense.refundedPaise)} refund',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: t.mint,
                      fontSize: 8.5,
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 2),
            Icon(Icons.chevron_right_rounded, size: 17, color: t.faint),
          ],
        ),
      ),
    );
  }
}

class _FilterChipPill extends StatelessWidget {
  const _FilterChipPill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Pressable(
      onTap: onTap,
      borderRadius: 18,
      child: AnimatedContainer(
        duration: AppMotion.fast,
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          gradient: selected
              ? LinearGradient(colors: [t.primary, t.primaryDeep])
              : null,
          color: selected ? null : t.glassFill,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? Colors.transparent : t.glassBorder,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 13, color: selected ? Colors.white : t.muted),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: selected ? Colors.white : t.ink,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
