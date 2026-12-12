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
import 'reports_screen.dart';
import 'tour_form_screen.dart';

Future<void> openTour(BuildContext context, String tourId) async {
  await Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => TourDetailScreen(tourId: tourId)),
  );
}

class TourDetailScreen extends StatefulWidget {
  const TourDetailScreen({super.key, required this.tourId});
  final String tourId;

  @override
  State<TourDetailScreen> createState() => _TourDetailScreenState();
}

class _TourDetailScreenState extends State<TourDetailScreen> {
  int _tab = 0;
  String? _dayFilter;

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final tour = controller.tourById(widget.tourId);
    if (tour == null) {
      return const Scaffold(
        body: Center(child: Text('This tour no longer exists.')),
      );
    }
    final t = AppTokens.of(context);
    final summary = LedgerEngine.tourSummary(tour);
    final negative = summary.remainingPaise < 0;
    final isActive = controller.activeTour?.id == tour.id;

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              PageHeader(
                title: tour.primaryLabel,
                subtitle: '${tour.title} · ${tour.dateRangeLabel}',
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppIconButton(
                      icon: const Icon(Icons.more_horiz_rounded, size: 20),
                      tooltip: 'Tour actions',
                      onPressed: () => _showTourMenu(context, tour, isActive),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
                  children: [
                    _TourHero(
                      tour: tour,
                      summary: summary,
                      isActive: isActive,
                      negative: negative,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _ActionTile(
                            icon: Icons.add_card_rounded,
                            label: 'Add advance',
                            caption: 'Money received',
                            onTap: () => showAdvanceSheet(context, tour: tour),
                          ),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: _ActionTile(
                            icon: Icons.picture_as_pdf_outlined,
                            label: 'Statement',
                            caption: 'PDF report',
                            onTap: () => showReportComposer(context, tour: tour),
                          ),
                        ),
                      ],
                    ),
                    if (tour.dailyBudgetPaise != null) ...[
                      const SizedBox(height: 12),
                      _BudgetStrip(tour: tour),
                    ],
                    const SizedBox(height: 16),
                    _TabBar(
                      index: _tab,
                      onChanged: (value) => setState(() {
                        _tab = value;
                        _dayFilter = null;
                      }),
                    ),
                    const SizedBox(height: 12),
                    if (_tab == 0 || _tab == 1) _DayChips(
                      tour: tour,
                      selected: _dayFilter,
                      onSelected: (value) => setState(() => _dayFilter = value),
                    ),
                    if (_tab == 0 || _tab == 1) const SizedBox(height: 12),
                    if (_tab == 0)
                      _Timeline(
                        tour: tour,
                        dayFilter: _dayFilter,
                        onQuickAdd: (date) => quickAddAndFeedback(
                          context,
                          tour: tour,
                          date: date,
                        ),
                      )
                    else if (_tab == 1)
                      _ExpensesTab(tour: tour, dayFilter: _dayFilter)
                    else if (_tab == 2)
                      _AdvancesTab(tour: tour)
                    else
                      _ReportsTab(tour: tour),
                    const SizedBox(height: 26),
                    _TourNotes(tour: tour),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: _tab == 2
          ? FloatingActionButton.extended(
              onPressed: () => showAdvanceSheet(context, tour: tour),
              backgroundColor: t.primary,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Advance'),
            )
          : FloatingActionButton.extended(
              onPressed: () => quickAddAndFeedback(
                context,
                tour: tour,
                date: _dayFilter ?? controller.defaultExpenseDate(tour),
              ),
              backgroundColor: t.primary,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Expense'),
            ),
    );
  }

  Future<void> _showTourMenu(
    BuildContext context,
    Tour tour,
    bool isActive,
  ) async {
    final controller = AppScope.read(context);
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
                title: tour.primaryLabel,
                subtitle: tour.dateRangeLabel,
              ),
              if (!isActive)
                ListTile(
                  leading: const Icon(Icons.flight_takeoff_rounded),
                  title: const Text('Make active tour'),
                  onTap: () => Navigator.of(sheetContext).pop('activate'),
                ),
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('Edit tour'),
                onTap: () => Navigator.of(sheetContext).pop('edit'),
              ),
              ListTile(
                leading: const Icon(Icons.receipt_long_outlined),
                title: const Text('Export expenses as CSV'),
                onTap: () => Navigator.of(sheetContext).pop('csv'),
              ),
              ListTile(
                leading: Icon(
                  tour.isActive
                      ? Icons.task_alt_rounded
                      : Icons.restart_alt_rounded,
                ),
                title: Text(
                  tour.isActive ? 'Mark as completed' : 'Reopen tour',
                ),
                onTap: () => Navigator.of(sheetContext).pop('status'),
              ),
              ListTile(
                leading: Icon(Icons.delete_outline_rounded, color: t.coral),
                title: Text(
                  'Delete tour',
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
    switch (action) {
      case 'activate':
        await controller.setActiveTour(tour.id);
        if (!context.mounted) return;
        showAppSnack(context, 'Active tour switched.');
      case 'edit':
        await Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => TourFormScreen(tourId: tour.id)),
        );
      case 'csv':
        await exportCsvForTour(context, tour);
      case 'status':
        if (!context.mounted) return;
        if (tour.isActive) {
          final confirmed = await showConfirmDialog(
            context,
            title: 'Mark tour as completed?',
            message:
                'You can still add expenses and reopen it later. It remains available in reports.',
            confirmLabel: 'Mark completed',
            icon: Icons.task_alt_rounded,
          );
          if (!confirmed || !context.mounted) return;
          await controller.setTourStatus(tour.id, TourStatus.completed);
        } else {
          await controller.setTourStatus(tour.id, TourStatus.active);
          await controller.setActiveTour(tour.id);
        }
      case 'delete':
        if (!context.mounted) return;
        final confirmed = await showConfirmDialog(
          context,
          title: 'Delete this tour?',
          message:
              '${tour.expenses.length} expenses, ${tour.advances.length} advances and all receipt files will be removed. This cannot be undone.',
          confirmLabel: 'Delete tour',
          destructive: true,
          icon: Icons.delete_forever_outlined,
        );
        if (!confirmed || !context.mounted) return;
        final navigator = Navigator.of(context);
        await controller.deleteTour(tour.id);
        navigator.pop();
    }
  }
}

class _TourHero extends StatelessWidget {
  const _TourHero({
    required this.tour,
    required this.summary,
    required this.isActive,
    required this.negative,
  });

  final Tour tour;
  final LedgerSummary summary;
  final bool isActive;
  final bool negative;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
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
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            top: -90,
            right: -60,
            child: Container(
              width: 230,
              height: 230,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    const Color(0xFF4CA7FF).withValues(alpha: 0.35),
                    const Color(0xFF4CA7FF).withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    StatusPill(
                      label: tour.status == TourStatus.active
                          ? (isActive ? 'ACTIVE' : 'OPEN')
                          : 'COMPLETED',
                      color: const Color(0xFF5EEAD4),
                      compact: true,
                    ),
                    const SizedBox(width: 7),
                    Text(
                      'Day ${_currentDay() ?? tour.dayCount} of ${tour.dayCount}',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.55),
                        fontSize: 9.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const Spacer(),
                    if (tour.projectRef.trim().isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          tour.projectRef,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 8.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  tour.destination.trim().isEmpty ? tour.title : tour.destination,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                        color: Colors.white,
                        fontSize: 32,
                        letterSpacing: -1.4,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${tour.title} · ${formatDateLong(tour.startDate)} – ${formatDateLong(tour.endDate)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.58),
                      ),
                ),
                const SizedBox(height: 15),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                  ),
                  child: Row(
                    children: [
                      _heroStat('GIVEN', formatPaise(summary.givenPaise), Colors.white),
                      _sep(),
                      _heroStat(
                        'REMAINING',
                        negative
                            ? '−${formatPaise(summary.remainingPaise.abs())}'
                            : formatPaise(summary.remainingPaise),
                        negative ? const Color(0xFFFFB4AD) : const Color(0xFF9FF3DA),
                      ),
                      _sep(),
                      _heroStat('SPENT', formatPaise(summary.spentPaise), Colors.white),
                    ],
                  ),
                ),
                if (tour.purpose.trim().isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(
                        Icons.flag_outlined,
                        size: 13,
                        color: Colors.white.withValues(alpha: 0.4),
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          tour.purpose,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context)
                              .textTheme
                              .labelSmall
                              ?.copyWith(
                                color: Colors.white.withValues(alpha: 0.55),
                                fontSize: 9,
                              ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  int? _currentDay() {
    final today = todayIso();
    for (var index = 0; index < datesBetween(tour.startDate, tour.endDate).length; index++) {
      if (datesBetween(tour.startDate, tour.endDate)[index] == today) {
        return index + 1;
      }
    }
    return null;
  }

  Widget _heroStat(String label, String value, Color color) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.42),
              fontSize: 7,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sep() => Container(
        width: 1,
        height: 24,
        margin: const EdgeInsets.symmetric(horizontal: 10),
        color: Colors.white.withValues(alpha: 0.1),
      );
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.label,
    required this.caption,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String caption;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Pressable(
      onTap: onTap,
      borderRadius: 18,
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: t.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: t.border),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: t.primary.withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, size: 18, color: t.primary),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: t.ink,
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                        ),
                  ),
                  Text(
                    caption,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: t.faint,
                          fontSize: 8.5,
                        ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, size: 16, color: t.faint),
          ],
        ),
      ),
    );
  }
}

class _BudgetStrip extends StatelessWidget {
  const _BudgetStrip({required this.tour});
  final Tour tour;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final total = tour.dailyBudgetPaise! * tour.dayCount;
    final spent = LedgerEngine.tourSummary(tour).spentPaise;
    final fraction = total <= 0 ? 0.0 : (spent / total).clamp(0.0, 1.0);
    final over = spent > total;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: over ? t.coralSoft.withValues(alpha: 0.65) : t.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: over ? t.coral.withValues(alpha: 0.2) : t.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(
                Icons.speed_rounded,
                size: 16,
                color: over ? t.coral : t.muted,
              ),
              const SizedBox(width: 7),
              Text(
                'Budget pace',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: over ? t.coral : t.ink,
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const Spacer(),
              Text(
                '${formatPaise(spent)} / ${formatPaise(total)}',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: over ? t.coral : t.muted,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          AnimatedBar(
            value: fraction,
            height: 6,
            color: over ? t.coral : t.primary,
          ),
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              '${formatPaise(tour.dailyBudgetPaise!)} per day × ${tour.dayCount} days. Not part of the ledger.',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: t.faint,
                    fontSize: 8.5,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TabBar extends StatelessWidget {
  const _TabBar({required this.index, required this.onChanged});
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    const labels = ['Timeline', 'Expenses', 'Advances', 'Reports'];
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: t.canvasAlt.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: t.border),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () {
                  onChanged(i);
                  hapticTap(context);
                },
                child: AnimatedContainer(
                  duration: AppMotion.fast,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: i == index ? t.surface : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: i == index
                        ? [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.05),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  child: Text(
                    labels[i],
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: i == index ? t.ink : t.muted,
                          fontWeight:
                              i == index ? FontWeight.w700 : FontWeight.w500,
                          fontSize: 9.5,
                        ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DayChips extends StatelessWidget {
  const _DayChips({
    required this.tour,
    required this.selected,
    required this.onSelected,
  });

  final Tour tour;
  final String? selected;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final dates = datesBetween(tour.startDate, tour.endDate);
    return SizedBox(
      height: 34,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _DayChip(
            label: 'All days',
            selected: selected == null,
            onTap: () => onSelected(null),
          ),
          for (var index = 0; index < dates.length; index++) ...[
            const SizedBox(width: 6),
            _DayChip(
              label: 'D${index + 1} · ${formatDateShort(dates[index])}',
              selected: selected == dates[index],
              onTap: () => onSelected(
                selected == dates[index] ? null : dates[index],
              ),
              color: t.primary,
            ),
          ],
        ],
      ),
    );
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.color,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Pressable(
      onTap: onTap,
      borderRadius: 18,
      child: AnimatedContainer(
        duration: AppMotion.fast,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? (color ?? t.ink) : t.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: selected ? (color ?? t.ink) : t.border),
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: selected ? Colors.white : t.muted,
                fontWeight: FontWeight.w600,
              ),
        ),
      ),
    );
  }
}

class _Timeline extends StatelessWidget {
  const _Timeline({
    required this.tour,
    required this.dayFilter,
    required this.onQuickAdd,
  });

  final Tour tour;
  final String? dayFilter;
  final ValueChanged<String> onQuickAdd;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    var days = LedgerEngine.days(tour, includeEmptyDays: true);
    if (dayFilter != null) {
      days = days.where((day) => day.date == dayFilter).toList();
    } else {
      days = days.where((day) => day.hasActivity).toList();
    }
    if (days.isEmpty) {
      return SoftCard(
        child: Column(
          children: [
            Icon(Icons.route_outlined, size: 32, color: t.faint),
            const SizedBox(height: 10),
            Text(
              dayFilter == null
                  ? 'No transactions yet'
                  : 'Nothing recorded on this day',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 4),
            Text(
              'Use the quick-add button to record the first expense.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: t.muted,
                  ),
            ),
          ],
        ),
      );
    }
    final dates = datesBetween(tour.startDate, tour.endDate);
    return Column(
      children: [
        for (var index = 0; index < days.length; index++) ...[
          _DayCard(
            tour: tour,
            day: days[index],
            dayNumber: dates.indexOf(days[index].date) + 1,
            onQuickAdd: () => onQuickAdd(days[index].date),
          ),
          if (index < days.length - 1) const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _DayCard extends StatelessWidget {
  const _DayCard({
    required this.tour,
    required this.day,
    required this.dayNumber,
    required this.onQuickAdd,
  });

  final Tour tour;
  final DayLedger day;
  final int dayNumber;
  final VoidCallback onQuickAdd;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final advances = tour.advances.where((advance) => advance.date == day.date).toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    final expenses = tour.expenses.where((expense) => expense.date == day.date).toList()
      ..sort((a, b) {
        final time = a.time.compareTo(b.time);
        if (time != 0) return time;
        return a.createdAt.compareTo(b.createdAt);
      });
    final negative = day.closingPaise < 0;
    return Container(
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: t.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(14, 11, 10, 11),
            decoration: BoxDecoration(
              color: t.canvasAlt.withValues(alpha: 0.5),
              border: Border(bottom: BorderSide(color: t.border)),
            ),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: t.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text(
                    'D$dayNumber',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: t.primary,
                          fontWeight: FontWeight.w800,
                          fontSize: 9.5,
                        ),
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        formatDateMedium(day.date),
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              color: t.ink,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      Text(
                        'Opening ${formatPaise(day.openingPaise)} · ${day.expenseCount} expense${day.expenseCount == 1 ? '' : 's'}',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: t.faint,
                              fontSize: 8.5,
                            ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      negative ? '−${formatPaise(day.closingPaise.abs())}' : formatPaise(day.closingPaise),
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: negative ? t.coral : t.ink,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    Text(
                      'closing',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: t.faint,
                            fontSize: 8,
                          ),
                    ),
                  ],
                ),
                const SizedBox(width: 4),
                GestureDetector(
                  onTap: onQuickAdd,
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: t.primary.withValues(alpha: 0.09),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(Icons.add_rounded, size: 16, color: t.primary),
                  ),
                ),
              ],
            ),
          ),
          if (advances.isEmpty && expenses.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'No transactions on this day.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: t.muted,
                    ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
              child: Column(
                children: [
                  for (final advance in advances)
                    _AdvanceLine(tour: tour, advance: advance),
                  for (final expense in expenses)
                    _ExpenseLine(tour: tour, expense: expense),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ExpenseLine extends StatelessWidget {
  const _ExpenseLine({required this.tour, required this.expense});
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
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 7),
        child: Row(
          children: [
            CategoryOrb(category: expense.category, size: 36),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    expense.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: t.ink,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  Row(
                    children: [
                      Text(
                        expense.category.label,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: t.faint,
                              fontSize: 8.5,
                            ),
                      ),
                      if (expense.time.isNotEmpty) ...[
                        Text(
                          ' · ${formatTime(expense.time)}',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: t.faint,
                                fontSize: 8.5,
                              ),
                        ),
                      ],
                      if (expense.receipts.isNotEmpty) ...[
                        const SizedBox(width: 5),
                        Icon(
                          Icons.attach_file_rounded,
                          size: 10,
                          color: t.mint,
                        ),
                        Text(
                          '${expense.receipts.length}',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: t.mint,
                                fontSize: 8.5,
                              ),
                        ),
                      ] else ...[
                        const SizedBox(width: 5),
                        Text(
                          'no receipt',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: t.amber,
                                fontSize: 8.5,
                              ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  formatPaise(net),
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: t.ink,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                if (expense.refundedPaise > 0)
                  Text(
                    '−${formatPaise(expense.refundedPaise)}',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: t.mint,
                          fontSize: 8,
                        ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AdvanceLine extends StatelessWidget {
  const _AdvanceLine({required this.tour, required this.advance});
  final Tour tour;
  final Advance advance;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Pressable(
      onTap: () => showAdvanceSheet(context, tour: tour, advance: advance),
      borderRadius: 12,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 7),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: t.mintSoft,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(
                Icons.south_west_rounded,
                size: 17,
                color: t.mint,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Advance received',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: t.ink,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  Text(
                    '${advance.method.label}'
                    '${advance.reference.trim().isEmpty ? '' : ' · ${advance.reference}'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: t.faint,
                          fontSize: 8.5,
                        ),
                  ),
                ],
              ),
            ),
            Text(
              '+${formatPaise(advance.amountPaise)}',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: t.mint,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExpensesTab extends StatelessWidget {
  const _ExpensesTab({required this.tour, required this.dayFilter});
  final Tour tour;
  final String? dayFilter;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    var expenses = [...tour.expenses];
    if (dayFilter != null) {
      expenses = expenses.where((expense) => expense.date == dayFilter).toList();
    }
    expenses.sort((a, b) {
      final date = b.date.compareTo(a.date);
      if (date != 0) return date;
      return b.createdAt.compareTo(a.createdAt);
    });
    if (expenses.isEmpty) {
      return SoftCard(
        child: Column(
          children: [
            Icon(Icons.receipt_long_outlined, size: 30, color: t.faint),
            const SizedBox(height: 10),
            Text(
              'No expenses here yet',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 4),
            Text(
              'Expenses appear here with their receipts and refunds.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: t.muted,
                  ),
            ),
          ],
        ),
      );
    }
    final total = expenses.fold<int>(0, (sum, expense) => sum + expense.amountPaise);
    final refunds = expenses.fold<int>(0, (sum, expense) => sum + expense.refundedPaise);
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: t.canvasAlt.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: t.border),
          ),
          child: Row(
            children: [
              Text(
                '${expenses.length} expenses',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: t.muted,
                    ),
              ),
              const Spacer(),
              Text(
                'Gross ${formatPaise(total)}',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: t.muted,
                    ),
              ),
              if (refunds > 0) ...[
                const SizedBox(width: 8),
                Text(
                  'Refunds ${formatPaise(refunds)}',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: t.mint,
                      ),
                ),
              ],
              const SizedBox(width: 8),
              Text(
                'Net ${formatPaise(total - refunds)}',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: t.ink,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        SoftCard(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Column(
            children: [
              for (var index = 0; index < expenses.length; index++) ...[
                _ExpenseLine(tour: tour, expense: expenses[index]),
                if (index < expenses.length - 1)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Divider(color: t.border, height: 1),
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _AdvancesTab extends StatelessWidget {
  const _AdvancesTab({required this.tour});
  final Tour tour;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final advances = [...tour.advances]
      ..sort((a, b) => a.date.compareTo(b.date));
    final total = advances.fold<int>(0, (sum, advance) => sum + advance.amountPaise);
    if (advances.isEmpty) {
      return SoftCard(
        child: Column(
          children: [
            Icon(Icons.account_balance_wallet_outlined, size: 30, color: t.faint),
            const SizedBox(height: 10),
            Text(
              'No advances recorded',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 4),
            Text(
              'Record the initial advance and any later top-ups. Advances drive the Given Amount.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: t.muted,
                  ),
            ),
            const SizedBox(height: 12),
            GhostButton(
              label: 'Add an advance',
              icon: Icons.add_rounded,
              onPressed: () => showAdvanceSheet(context, tour: tour),
            ),
          ],
        ),
      );
    }
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: t.mintSoft.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: t.mint.withValues(alpha: 0.15)),
          ),
          child: Row(
            children: [
              Icon(Icons.account_balance_wallet_rounded, size: 20, color: t.mint),
              const SizedBox(width: 9),
              Text(
                'Total advances',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: t.muted,
                    ),
              ),
              const Spacer(),
              Text(
                formatPaise(total),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: t.mint,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        SoftCard(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Column(
            children: [
              for (var index = 0; index < advances.length; index++) ...[
                _AdvanceLine(tour: tour, advance: advances[index]),
                if (index < advances.length - 1)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Divider(color: t.border, height: 1),
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _ReportsTab extends StatelessWidget {
  const _ReportsTab({required this.tour});
  final Tour tour;

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final t = AppTokens.of(context);
    final reports = controller.reportsForTour(tour.id);
    return Column(
      children: [
        SoftCard(
          color: t.primary.withValues(alpha: 0.06),
          borderColor: t.primary.withValues(alpha: 0.15),
          child: Row(
            children: [
              Icon(Icons.picture_as_pdf_rounded, size: 24, color: t.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Generate a statement',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Full tour, one day, or a custom period. A4 PDF with category and day summaries.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: t.muted,
                            height: 1.4,
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              PrimaryButton(
                label: 'New',
                icon: Icons.add_rounded,
                expand: false,
                compact: true,
                onPressed: () => showReportComposer(context, tour: tour),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (reports.isEmpty)
          SoftCard(
            child: Text(
              'No statements generated for this tour yet.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: t.muted,
                  ),
            ),
          )
        else
          for (var index = 0; index < reports.length; index++) ...[
            _ReportRow(record: reports[index]),
            if (index < reports.length - 1) const SizedBox(height: 8),
          ],
      ],
    );
  }
}

class _ReportRow extends StatelessWidget {
  const _ReportRow({required this.record});
  final ReportRecord record;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return SoftCard(
      padding: const EdgeInsets.all(13),
      onTap: () => openReportPreview(context, record),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: t.primary.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              Icons.picture_as_pdf_outlined,
              size: 19,
              color: t.primary,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  record.scopeLabel,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: t.ink,
                        fontWeight: FontWeight.w600,
                      ),
                ),
                Text(
                  '${formatDateShort(record.periodStart)} – ${formatDateShort(record.periodEnd)} · ${record.pageCount} page${record.pageCount == 1 ? '' : 's'}',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: t.faint,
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
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: record.remainingPaise < 0 ? t.coral : t.ink,
                      fontWeight: FontWeight.w700,
                    ),
              ),
              Text(
                dayLabel(isoDate(record.generatedAt)),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: t.faint,
                      fontSize: 8,
                    ),
              ),
            ],
          ),
          Icon(Icons.chevron_right_rounded, size: 18, color: t.faint),
        ],
      ),
    );
  }
}

class _TourNotes extends StatelessWidget {
  const _TourNotes({required this.tour});
  final Tour tour;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final issues = LedgerEngine.dateIssues(tour);
    final summary = LedgerEngine.tourSummary(tour);
    return SoftCard(
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.fact_check_outlined, size: 17, color: t.muted),
              const SizedBox(width: 7),
              Text(
                'Record health',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: t.ink,
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const Spacer(),
              StatusPill(
                label: issues.isEmpty ? 'CLEAN' : '${issues.length} ISSUES',
                color: issues.isEmpty ? t.mint : t.amber,
                compact: true,
                icon: issues.isEmpty
                    ? Icons.check_circle_outline_rounded
                    : Icons.warning_amber_rounded,
              ),
            ],
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${summary.expenseCount} expenses · ${summary.receiptCount} receipt${summary.receiptCount == 1 ? '' : 's'} · ${summary.missingReceiptCount} missing',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: t.muted,
                        fontSize: 9.5,
                      ),
                ),
              ),
              Text(
                '${tour.advances.length} advances',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: t.muted,
                      fontSize: 9.5,
                    ),
              ),
            ],
          ),
          if (tour.notes.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: t.canvasAlt.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                tour.notes,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: t.muted,
                      height: 1.45,
                    ),
              ),
            ),
          ],
          if (issues.isNotEmpty) ...[
            const SizedBox(height: 8),
            for (final issue in issues.take(3))
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.warning_amber_rounded, size: 13, color: t.amber),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        issue,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: t.amber,
                              fontSize: 9,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

Future<void> showAdvanceSheet(
  BuildContext context, {
  required Tour tour,
  Advance? advance,
}) async {
  await showAppSheet(
    context,
    builder: (_) => _AdvanceSheet(tour: tour, advance: advance),
  );
}

class _AdvanceSheet extends StatefulWidget {
  const _AdvanceSheet({required this.tour, this.advance});
  final Tour tour;
  final Advance? advance;

  @override
  State<_AdvanceSheet> createState() => _AdvanceSheetState();
}

class _AdvanceSheetState extends State<_AdvanceSheet> {
  final _amount = TextEditingController();
  final _reference = TextEditingController();
  final _note = TextEditingController();
  late String _date;
  late final TextEditingController _dateText;
  late PaymentMethod _method;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final advance = widget.advance;
    _date = advance?.date ??
        AppScope.readOrNull(context)?.defaultExpenseDate(widget.tour) ??
        widget.tour.startDate;
    _dateText = TextEditingController(text: formatDateLong(_date));
    _method = advance?.method ??
        AppScope.readOrNull(context)?.settings.defaultPaymentMethod ??
        PaymentMethod.cash;
    if (advance != null) {
      _amount.text = formatPaise(advance.amountPaise, symbol: false)
          .replaceAll(',', '');
      _reference.text = advance.reference;
      _note.text = advance.note;
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _reference.dispose();
    _note.dispose();
    _dateText.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: parseIsoDate(_date),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'Advance received date',
    );
    if (picked != null) {
      setState(() {
        _date = isoDate(picked);
        _dateText.text = formatDateLong(_date);
      });
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    final int amount;
    try {
      amount = parseMoneyToPaise(_amount.text);
    } on MoneyParseException catch (error) {
      setState(() => _error = error.message);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final controller = AppScope.read(context);
    try {
      if (widget.advance == null) {
        await controller.addAdvance(
          tourId: widget.tour.id,
          amountPaise: amount,
          date: _date,
          method: _method,
          reference: _reference.text,
          note: _note.text,
        );
      } else {
        await controller.updateAdvance(
          tourId: widget.tour.id,
          advanceId: widget.advance!.id,
          amountPaise: amount,
          date: _date,
          method: _method,
          reference: _reference.text,
          note: _note.text,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop();
      showAppSnack(
        context,
        widget.advance == null ? 'Advance added.' : 'Advance updated.',
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = '$error';
      });
    }
  }

  Future<void> _delete() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete this advance?',
      message:
          '${formatPaise(widget.advance!.amountPaise)} received on ${formatDateLong(widget.advance!.date)} will be removed from the ledger.',
      confirmLabel: 'Delete',
      destructive: true,
      icon: Icons.delete_outline_rounded,
    );
    if (!confirmed || !mounted) return;
    await AppScope.read(context).deleteAdvance(
      widget.tour.id,
      widget.advance!.id,
    );
    if (!mounted) return;
    Navigator.of(context).pop();
    showAppSnack(context, 'Advance deleted.');
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SheetHandle(),
              const SizedBox(height: 4),
              SheetTitle(
                title: widget.advance == null
                    ? 'Record an advance'
                    : 'Edit advance',
                subtitle: 'Money received for this tour',
              ),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: t.primary.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline_rounded, size: 17, color: t.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Advances increase the Given Amount. Add later top-ups here too.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: t.muted,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              FieldLabel('Amount'),
              TextField(
                controller: _amount,
                autofocus: widget.advance == null,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: Theme.of(context).textTheme.headlineSmall,
                decoration: InputDecoration(
                  prefixText: '₹ ',
                  hintText: '5000.00',
                  errorText: _error,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FieldLabel('Date'),
                        TextField(
                          readOnly: true,
                          controller: _dateText,
                          onTap: _pickDate,
                          decoration: const InputDecoration(
                            prefixIcon: Icon(Icons.event_rounded, size: 18),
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
                        FieldLabel('Method'),
                        DropdownButtonFormField<PaymentMethod>(
                          initialValue: _method,
                          onChanged: (value) {
                            if (value != null) setState(() => _method = value);
                          },
                          items: [
                            for (final method in PaymentMethod.values)
                              DropdownMenuItem(
                                value: method,
                                child: Text(
                                  method.label,
                                  style: Theme.of(context).textTheme.bodySmall,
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
              FieldLabel('Reference', optional: true),
              TextField(
                controller: _reference,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  hintText: 'NEFT / UPI / voucher no.',
                ),
              ),
              const SizedBox(height: 12),
              FieldLabel('Note', optional: true),
              TextField(
                controller: _note,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: 'e.g. Initial advance',
                ),
              ),
              const SizedBox(height: 18),
              PrimaryButton(
                label: widget.advance == null ? 'Add advance' : 'Save changes',
                icon: Icons.check_rounded,
                loading: _saving,
                onPressed: _save,
              ),
              if (widget.advance != null) ...[
                const SizedBox(height: 4),
                Center(
                  child: TextButton.icon(
                    onPressed: _delete,
                    icon: const Icon(Icons.delete_outline_rounded, size: 17),
                    label: const Text('Delete advance'),
                    style: TextButton.styleFrom(foregroundColor: t.coral),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
