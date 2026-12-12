import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/ledger.dart';
import '../../core/money.dart';
import '../../models.dart';
import '../../theme/app_theme.dart';
import '../widgets/common.dart';
import 'reports_screen.dart';
import 'tour_detail_screen.dart';
import 'tour_form_screen.dart';

class ToursScreen extends StatefulWidget {
  const ToursScreen({super.key});

  @override
  State<ToursScreen> createState() => _ToursScreenState();
}

class _ToursScreenState extends State<ToursScreen> {
  int _filter = 0; // 0 all, 1 active, 2 completed
  bool _searching = false;
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final t = AppTokens.of(context);
    final all = controller.allTours;
    final query = _search.text.trim().toLowerCase();
    final tours = all.where((tour) {
      if (_filter == 1 && !tour.isActive) return false;
      if (_filter == 2 && tour.isActive) return false;
      if (query.isEmpty) return true;
      return tour.title.toLowerCase().contains(query) ||
          tour.destination.toLowerCase().contains(query) ||
          tour.purpose.toLowerCase().contains(query) ||
          tour.projectRef.toLowerCase().contains(query);
    }).toList();
    final activeCount = all.where((tour) => tour.isActive).length;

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
                    'Tours',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          letterSpacing: -0.9,
                        ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$activeCount active · ${all.length - activeCount} completed',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: t.muted,
                        ),
                  ),
                ],
              ),
            ),
            AppIconButton(
              icon: Icon(
                _searching ? Icons.close_rounded : Icons.search_rounded,
                size: 20,
              ),
              tooltip: 'Search tours',
              onPressed: () {
                setState(() {
                  _searching = !_searching;
                  if (!_searching) _search.clear();
                });
              },
            ),
            const SizedBox(width: 8),
            AppIconButton(
              icon: const Icon(Icons.add_rounded, size: 22),
              tooltip: 'New tour',
              filled: true,
              onPressed: () => _openForm(context),
            ),
          ],
        ),
        if (_searching) ...[
          const SizedBox(height: 14),
          TextField(
            controller: _search,
            autofocus: true,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Search destination, title or project',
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
        ],
        const SizedBox(height: 16),
        Row(
          children: [
            _FilterChip(
              label: 'All',
              count: all.length,
              selected: _filter == 0,
              onTap: () => setState(() => _filter = 0),
            ),
            const SizedBox(width: 7),
            _FilterChip(
              label: 'Active',
              count: activeCount,
              selected: _filter == 1,
              onTap: () => setState(() => _filter = 1),
            ),
            const SizedBox(width: 7),
            _FilterChip(
              label: 'Completed',
              count: all.length - activeCount,
              selected: _filter == 2,
              onTap: () => setState(() => _filter = 2),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (all.isEmpty)
          EmptyState(
            icon: Icons.luggage_outlined,
            title: 'No tours yet',
            message:
                'Create a tour to group advances, expenses and refunds into one clean statement.',
            primaryLabel: 'Create a tour',
            onPrimary: () => _openForm(context),
            secondaryLabel: 'Load sample tour',
            onSecondary: () async {
              await controller.loadSampleTour();
              if (!context.mounted) return;
              showAppSnack(context, 'Sample tour loaded.');
            },
          )
        else if (tours.isEmpty)
          EmptyState(
            icon: Icons.search_off_rounded,
            title: 'Nothing matches',
            message: _searching
                ? 'Try a different destination, title or project reference.'
                : 'No tours in this filter yet.',
          )
        else
          for (var index = 0; index < tours.length; index++) ...[
            Reveal(
              index: index,
              child: _TourCard(
                tour: tours[index],
                isCurrent: tours[index].id == controller.activeTour?.id,
                onOpen: () => openTour(context, tours[index].id),
                onMenu: () => _showMenu(context, tours[index]),
              ),
            ),
            if (index < tours.length - 1) const SizedBox(height: 10),
          ],
      ],
    );
  }

  Future<void> _openForm(BuildContext context, {String? tourId}) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => TourFormScreen(tourId: tourId)),
    );
  }

  Future<void> _showMenu(BuildContext context, Tour tour) async {
    final controller = AppScope.read(context);
    final isCurrent = controller.activeTour?.id == tour.id;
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
                subtitle: '${tour.title} · ${tour.dateRangeLabel}',
              ),
              if (!isCurrent)
                ListTile(
                  leading: const Icon(Icons.flight_takeoff_rounded),
                  title: const Text('Make this the active tour'),
                  onTap: () => Navigator.of(sheetContext).pop('activate'),
                ),
              ListTile(
                leading: const Icon(Icons.open_in_new_rounded),
                title: const Text('Open tour'),
                onTap: () => Navigator.of(sheetContext).pop('open'),
              ),
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('Edit tour details'),
                onTap: () => Navigator.of(sheetContext).pop('edit'),
              ),
              ListTile(
                leading: const Icon(Icons.picture_as_pdf_outlined),
                title: const Text('Generate statement'),
                onTap: () => Navigator.of(sheetContext).pop('report'),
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
        showAppSnack(context, '${tour.primaryLabel} is now active.');
      case 'open':
        await openTour(context, tour.id);
      case 'edit':
        await _openForm(context, tourId: tour.id);
      case 'report':
        await showReportComposer(context, tour: tour);
      case 'status':
        if (tour.isActive) {
          final confirmed = await showConfirmDialog(
            context,
            title: 'Mark tour as completed?',
            message:
                'You can still add expenses or reopen it later. Completed tours stay in Reports and the tour list.',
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
        await _deleteTour(context, tour);
    }
  }

  Future<void> _deleteTour(BuildContext context, Tour tour) async {
    final controller = AppScope.read(context);
    final summary = LedgerEngine.tourSummary(tour);
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete this tour?',
      message:
          '${tour.primaryLabel} · ${tour.dateRangeLabel}\n\n'
          '${tour.expenses.length} expenses, ${tour.advances.length} advances and all receipt files will be removed. '
          'The statement history for this tour is deleted too.\n\n'
          'Net spent ${formatPaise(summary.spentPaise)}. This cannot be undone.',
      confirmLabel: 'Delete tour',
      destructive: true,
      icon: Icons.delete_forever_outlined,
    );
    if (!confirmed || !context.mounted) return;
    await controller.deleteTour(tour.id);
    if (!context.mounted) return;
    showAppSnack(context, 'Tour deleted.');
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Pressable(
      onTap: onTap,
      borderRadius: 20,
      child: AnimatedContainer(
        duration: AppMotion.fast,
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? t.ink : t.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? t.ink : t.border),
        ),
        child: Row(
          children: [
            Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: selected ? t.surface : t.muted,
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(width: 5),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: selected
                    ? t.surface.withValues(alpha: 0.18)
                    : t.canvasAlt,
                borderRadius: BorderRadius.circular(7),
              ),
              child: Text(
                '$count',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: selected ? t.surface : t.faint,
                      fontSize: 8.5,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TourCard extends StatelessWidget {
  const _TourCard({
    required this.tour,
    required this.isCurrent,
    required this.onOpen,
    required this.onMenu,
  });

  final Tour tour;
  final bool isCurrent;
  final VoidCallback onOpen;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final summary = LedgerEngine.tourSummary(tour);
    final negative = summary.remainingPaise < 0;
    final zero = summary.remainingPaise == 0;
    final tone = negative ? t.coral : (zero ? t.mint : t.mint);

    return Pressable(
      onTap: onOpen,
      borderRadius: 22,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: t.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: isCurrent ? t.primary.withValues(alpha: 0.5) : t.border,
            width: isCurrent ? 1.4 : 1,
          ),
          boxShadow: isCurrent
              ? [
                  BoxShadow(
                    color: t.primary.withValues(alpha: t.isDark ? 0.18 : 0.07),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ]
              : null,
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
                    gradient: LinearGradient(
                      colors: tour.isActive
                          ? [t.primary, t.primaryDeep]
                          : [t.faint.withValues(alpha: 0.55), t.faint.withValues(alpha: 0.35)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    tour.isActive ? Icons.flight_takeoff_rounded : Icons.luggage_rounded,
                    color: Colors.white,
                    size: 21,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tour.primaryLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.2,
                            ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${tour.title} · ${tour.dateRangeLabel}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: t.muted,
                              fontSize: 10,
                            ),
                      ),
                    ],
                  ),
                ),
                StatusPill(
                  label: tour.isActive
                      ? (isCurrent ? 'ACTIVE' : 'OPEN')
                      : 'DONE',
                  color: tour.isActive ? t.primary : t.faint,
                  compact: true,
                ),
                const SizedBox(width: 2),
                GestureDetector(
                  onTap: onMenu,
                  child: Padding(
                    padding: const EdgeInsets.all(5),
                    child: Icon(
                      Icons.more_horiz_rounded,
                      size: 20,
                      color: t.faint,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 15),
            Row(
              children: [
                _CardMetric(label: 'GIVEN', value: formatPaise(summary.givenPaise)),
                _CardMetric(label: 'SPENT', value: formatPaise(summary.spentPaise)),
                _CardMetric(
                  label: negative ? 'TO CLAIM' : 'REMAINING',
                  value: negative
                      ? formatPaise(-summary.remainingPaise)
                      : formatPaise(summary.remainingPaise),
                  color: tone,
                ),
                const Spacer(),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${tour.expenses.length} expenses',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: t.faint,
                            fontSize: 8.5,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Icon(
                          summary.missingReceiptCount > 0
                              ? Icons.receipt_outlined
                              : Icons.check_circle_outline_rounded,
                          size: 12,
                          color: summary.missingReceiptCount > 0
                              ? t.amber
                              : t.mint,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          summary.missingReceiptCount > 0
                              ? '${summary.missingReceiptCount} missing'
                              : 'All receipted',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: summary.missingReceiptCount > 0
                                    ? t.amber
                                    : t.mint,
                                fontSize: 8.5,
                              ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CardMetric extends StatelessWidget {
  const _CardMetric({required this.label, required this.value, this.color});
  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Padding(
      padding: const EdgeInsets.only(right: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: t.faint,
                  fontSize: 7.5,
                  letterSpacing: 0.6,
                ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: color ?? t.ink,
                  fontWeight: FontWeight.w700,
                  fontSize: 11,
                ),
          ),
        ],
      ),
    );
  }
}
