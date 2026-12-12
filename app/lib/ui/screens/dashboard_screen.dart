import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/dates.dart';
import '../../core/ledger.dart';
import '../../core/money.dart';
import '../../models.dart';
import '../../state/app_controller.dart';
import '../../theme/app_theme.dart';
import '../widgets/category_bits.dart';
import '../widgets/common.dart';
import '../widgets/financial.dart';
import '../widgets/quick_add_sheet.dart';
import 'backup_screen.dart';
import 'expense_detail_screen.dart';
import 'expense_form_screen.dart';
import 'reports_screen.dart';
import 'settings_screen.dart';
import 'tour_detail_screen.dart';
import 'tour_form_screen.dart';
import 'tours_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final t = AppTokens.of(context);
    final tour = controller.activeTour;
    final profile = controller.profile;
    final hasTours = controller.data.tours.isNotEmpty;

    return RefreshIndicator(
      onRefresh: controller.refreshStats,
      color: t.primary,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 118),
        children: [
          _Header(profile: profile, hasTours: hasTours),
          const SizedBox(height: 18),
          if (!hasTours)
            _NoTourState(onCreate: () => _createTour(context))
          else if (tour == null)
            const EmptyState(
              icon: Icons.luggage_outlined,
              title: 'No active tour',
              message: 'Create a tour to start tracking.',
            )
          else ...[
            Reveal(
              index: 0,
              child: _TourHero(
                tour: tour,
                onOpen: () => openTour(context, tour.id),
                onSwitch: () => _switchTour(context, tour),
              ),
            ),
            const SizedBox(height: 14),
            Reveal(
              index: 1,
              child: KpiTrio(
                summary: controller.activeSummary(),
                onRemainingTap: () => openTour(context, tour.id),
              ),
            ),
            const SizedBox(height: 12),
            Reveal(
              index: 2,
              child: _DashboardActions(tour: tour),
            ),
            const SizedBox(height: 12),
            Reveal(
              index: 3,
              child: SettlementCard(
                summary: controller.activeSummary(),
                actionLabel: 'Full statement',
                onAction: () => showReportComposer(context, tour: tour),
              ),
            ),
            const SizedBox(height: 20),
            Reveal(
              index: 4,
              child: _QuickAddBoard(tour: tour),
            ),
            const SizedBox(height: 20),
            Reveal(
              index: 5,
              child: _TodayCard(tour: tour),
            ),
            const SizedBox(height: 20),
            Reveal(
              index: 6,
              child: _RecentSection(tour: tour),
            ),
            const SizedBox(height: 20),
            Reveal(
              index: 7,
              child: _CategoryInsights(tour: tour),
            ),
            if (_shouldNudgeBackup(controller)) ...[
              const SizedBox(height: 20),
              Reveal(
                index: 8,
                child: _BackupNudge(
                  lastBackup: controller.settings.lastBackupAt,
                  onBackup: () => openBackupScreen(context),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  bool _shouldNudgeBackup(AppController controller) {
    if (controller.data.tours.isEmpty) return false;
    final last = controller.settings.lastBackupAt;
    if (last == null) return true;
    return DateTime.now().difference(last).inDays >= 14;
  }

  Future<void> _createTour(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const TourFormScreen()),
    );
  }

  Future<void> _switchTour(BuildContext context, Tour current) async {
    final controller = AppScope.read(context);
    final result = await showAppSheet<String>(
      context,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SheetHandle(),
            const SheetTitle(
              title: 'Switch active tour',
              subtitle: 'Only the active tour appears on this dashboard.',
            ),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.5,
              ),
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final item in controller.allTours)
                    ListTile(
                      onTap: () => Navigator.of(sheetContext).pop(item.id),
                      leading: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: item.isActive
                              ? AppTokens.of(sheetContext)
                                  .primary
                                  .withValues(alpha: 0.1)
                              : AppTokens.of(sheetContext).canvasAlt,
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Icon(
                          item.isActive
                              ? Icons.flight_takeoff_rounded
                              : Icons.luggage_outlined,
                          size: 20,
                          color: item.isActive
                              ? AppTokens.of(sheetContext).primary
                              : AppTokens.of(sheetContext).muted,
                        ),
                      ),
                      title: Text(
                        item.primaryLabel,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        '${item.title} · ${item.dateRangeLabel} · ${item.status.label}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: item.id == current.id
                          ? Icon(
                              Icons.check_circle_rounded,
                              color: AppTokens.of(sheetContext).mint,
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
                      label: const Text('Manage tours'),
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
      ),
    );
    if (!context.mounted || result == null) return;
    if (result == '__manage__') {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => const Scaffold(
            body: AppBackground(
              child: SafeArea(bottom: false, child: ToursScreen()),
            ),
          ),
        ),
      );
    } else if (result == '__new__') {
      await _createTour(context);
    } else {
      await controller.setActiveTour(result);
    }
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.profile, required this.hasTours});

  final Profile profile;
  final bool hasTours;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good morning'
        : hour < 17
            ? 'Good afternoon'
            : 'Good evening';
    final name = profile.employeeName.trim();
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$greeting${name.isEmpty ? '' : ','}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: t.muted,
                    ),
              ),
              const SizedBox(height: 1),
              Text(
                name.isEmpty ? 'Tour Expense' : name.split(' ').first,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      letterSpacing: -0.9,
                    ),
              ),
            ],
          ),
        ),
        AppIconButton(
          icon: Icon(
            Theme.of(context).brightness == Brightness.dark
                ? Icons.light_mode_rounded
                : Icons.dark_mode_rounded,
            size: 19,
          ),
          tooltip: 'Toggle dark mode',
          onPressed: () {
            final controller = AppScope.read(context);
            final isDark = Theme.of(context).brightness == Brightness.dark;
            controller.updateSettings((settings) {
              settings.themeMode = isDark ? 'light' : 'dark';
            });
            hapticTap(context);
          },
        ),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const SettingsScreen()),
          ),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF2F97FF), Color(0xFF1766C2)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.35),
                width: 1.5,
              ),
            ),
            child: Center(
              child: Text(
                profile.initials,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.2,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _NoTourState extends StatelessWidget {
  const _NoTourState({required this.onCreate});
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: t.border),
      ),
      child: Column(
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  t.primary.withValues(alpha: 0.22),
                  t.primary.withValues(alpha: 0.04),
                ],
              ),
              border: Border.all(color: t.border),
            ),
            child: Icon(Icons.flight_takeoff_rounded, size: 32, color: t.primary),
          ),
          const SizedBox(height: 18),
          Text(
            'Plan your first tour',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 7),
          Text(
            'Create a trip, record the advance you received, and add expenses as they happen. Balances update instantly.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: t.muted,
                  height: 1.5,
                ),
          ),
          const SizedBox(height: 20),
          PrimaryButton(
            label: 'Create a tour',
            icon: Icons.add_rounded,
            onPressed: onCreate,
          ),
          const SizedBox(height: 4),
          GhostButton(
            label: 'Load the sample tour',
            icon: Icons.science_outlined,
            onPressed: () async {
              final controller = AppScope.read(context);
              await controller.loadSampleTour();
              if (!context.mounted) return;
              showAppSnack(context, 'Sample tour loaded.');
            },
          ),
        ],
      ),
    );
  }
}

class _TourHero extends StatelessWidget {
  const _TourHero({
    required this.tour,
    required this.onOpen,
    required this.onSwitch,
  });

  final Tour tour;
  final VoidCallback onOpen;
  final VoidCallback onSwitch;

  @override
  Widget build(BuildContext context) {
    final summary = LedgerEngine.tourSummary(tour);
    final today = DateTime.now();
    final start = parseIsoDate(tour.startDate);
    var dayNumber = today.difference(DateTime(start.year, start.month, start.day)).inDays + 1;
    dayNumber = dayNumber.clamp(1, tour.dayCount);
    final progress = summary.givenPaise > 0
        ? (summary.spentPaise / summary.givenPaise).clamp(0.0, 1.0)
        : (summary.spentPaise > 0 ? 1.0 : 0.0);
    final negative = summary.remainingPaise < 0;
    return Pressable(
      onTap: onOpen,
      borderRadius: 26,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          gradient: const LinearGradient(
            colors: [Color(0xFF0B2039), Color(0xFF12508E)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF12508E).withValues(alpha: 0.26),
              blurRadius: 30,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Positioned(
              top: -80,
              right: -50,
              child: Container(
                width: 220,
                height: 220,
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
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.11),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 5,
                              height: 5,
                              decoration: const BoxDecoration(
                                color: Color(0xFF5EEAD4),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              tour.status == TourStatus.active
                                  ? 'ACTIVE TOUR'
                                  : 'COMPLETED',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 8,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.9,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: onSwitch,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.swap_horiz_rounded,
                                color: Colors.white70,
                                size: 14,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                'Switch',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(
                                      color: Colors.white70,
                                      fontSize: 9,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    tour.primaryLabel,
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
                    '${tour.title} · ${tour.dateRangeLabel}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.6),
                        ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      _heroMeta('DAY $dayNumber', 'of ${tour.dayCount}'),
                      _heroSeparator(),
                      _heroMeta(
                        formatPaise(summary.givenPaise),
                        'given',
                      ),
                      _heroSeparator(),
                      _heroMeta(
                        negative ? '−${formatPaise(summary.remainingPaise.abs())}' : formatPaise(summary.remainingPaise),
                        negative ? 'to claim' : 'remaining',
                        color: negative ? const Color(0xFFFFB4AD) : const Color(0xFF9FF3DA),
                      ),
                      const Spacer(),
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.arrow_forward_rounded,
                          color: Colors.white,
                          size: 16,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (summary.givenPaise > 0) ...[
                    Row(
                      children: [
                        Text(
                          'Advance used',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.72),
                            fontSize: 9.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          formatPercentTenths(
                            usedPercentTenths(
                              summary.spentPaise,
                              summary.givenPaise,
                            ),
                          ),
                          style: TextStyle(
                            color: negative
                                ? const Color(0xFFFFB4AD)
                                : const Color(0xFF9FF3DA),
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(5),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 5,
                        backgroundColor: Colors.white.withValues(alpha: 0.16),
                        valueColor: AlwaysStoppedAnimation(
                          negative
                              ? const Color(0xFFFF8A80)
                              : const Color(0xFF5EEAD4),
                        ),
                      ),
                    ),
                  ] else
                    Text(
                      'No advance recorded yet · spending will show as claimable',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.65),
                        fontSize: 9.5,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _heroMeta(String value, String label, {Color? color}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: TextStyle(
            color: color ?? Colors.white,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.45),
            fontSize: 8,
          ),
        ),
      ],
    );
  }

  Widget _heroSeparator() => Container(
        width: 1,
        height: 22,
        margin: const EdgeInsets.symmetric(horizontal: 10),
        color: Colors.white.withValues(alpha: 0.1),
      );
}

class _DashboardActions extends StatelessWidget {
  const _DashboardActions({required this.tour});
  final Tour tour;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Column(
      children: [
        PrimaryButton(
          label: 'Add expense',
          icon: Icons.add_rounded,
          onPressed: () => quickAddAndFeedback(context, tour: tour),
        ),
        const SizedBox(height: 9),
        Row(
          children: [
            Expanded(
              child: SoftCard(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                radius: 18,
                onTap: () => showAdvanceSheet(context, tour: tour),
                child: Row(
                  children: [
                    BlueIconTile(
                      icon: Icons.add_card_rounded,
                      size: 34,
                      prominent: false,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Add advance',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              color: t.ink,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            'Company funds',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: t.muted,
                              fontSize: 9,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: SoftCard(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                radius: 18,
                onTap: () => showReportComposer(context, tour: tour),
                child: Row(
                  children: [
                    BlueIconTile(
                      icon: Icons.picture_as_pdf_rounded,
                      size: 34,
                      prominent: false,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Generate PDF',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              color: t.ink,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            'Day-wise report',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: t.muted,
                              fontSize: 9,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _QuickAddBoard extends StatelessWidget {
  const _QuickAddBoard({required this.tour});
  final Tour tour;

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final t = AppTokens.of(context);
    final date = controller.defaultExpenseDate(tour);
    const defaultQuick = [
      ExpenseCategory.water,
      ExpenseCategory.teaSnacks,
      ExpenseCategory.drinks,
      ExpenseCategory.lunch,
      ExpenseCategory.dinner,
      ExpenseCategory.breakfast,
      ExpenseCategory.localConveyance,
      ExpenseCategory.busTrainFlight,
    ];
    final favs = controller.settings.favoriteCategories
        .map(ExpenseCategory.fromCode)
        .where((c) => c != ExpenseCategory.other)
        .toList();
    final tiles = <ExpenseCategory>[
      ...favs,
      ...defaultQuick.where((c) => !favs.contains(c)),
    ].take(8).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeading(
          title: 'Quick add per-day items',
          subtitle: 'For ${dayLabel(date).toLowerCase()} · ${formatDateLong(date)}',
          actionLabel: 'All 12',
          onAction: () => quickAddAndFeedback(context, tour: tour, date: date),
        ),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: tiles.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 0.96,
          ),
          itemBuilder: (context, index) => _QuickCategory(
            category: tiles[index],
            onTap: () => quickAddAndFeedback(
              context,
              tour: tour,
              category: tiles[index],
              date: date,
            ),
          ),
        ),
        const SizedBox(height: 10),
        SoftCard(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ExpenseFormScreen(
                tourId: tour.id,
                initialDate: date,
              ),
            ),
          ),
          radius: 18,
          color: t.glassTint,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            children: [
              const BlueIconTile(
                icon: Icons.edit_note_rounded,
                size: 36,
                prominent: true,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Manual add (full expense form)',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: t.ink,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    Text(
                      'Merchant, bill no., conveyance route & receipts',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: t.muted,
                            fontSize: 9.5,
                          ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, size: 20, color: t.primary),
            ],
          ),
        ),
      ],
    );
  }
}

class _QuickCategory extends StatelessWidget {
  const _QuickCategory({required this.category, required this.onTap});
  final ExpenseCategory category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final color = categoryColor(context, category);
    return SoftCard(
      onTap: onTap,
      radius: 18,
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: color.withValues(alpha: t.isDark ? 0.18 : 0.12),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(categoryIcon(category), size: 17, color: color),
          ),
          const SizedBox(height: 6),
          Text(
            category.label == 'Bus / Train / Flight'
                ? 'Travel'
                : category.label == 'Local Conveyance'
                ? 'Conveyance'
                : category.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: t.ink,
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}

class _TodayCard extends StatelessWidget {
  const _TodayCard({required this.tour});
  final Tour tour;

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final t = AppTokens.of(context);
    final today = controller.defaultExpenseDate(tour);
    final day = LedgerEngine.day(tour, today);
    final spent = day?.spentPaise ?? 0;
    final budget = tour.dailyBudgetPaise;
    final progress = budget == null || budget <= 0
        ? null
        : (spent / budget).clamp(0.0, 1.0);
    final overBudget = budget != null && spent > budget;
    final negative = (day?.closingPaise ?? 0) < 0;

    return SoftCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: t.primary.withValues(alpha: 0.09),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  Icons.today_rounded,
                  size: 18,
                  color: t.primary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      dayLabel(today),
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    Text(
                      '${formatDateMedium(today)} · closing ${formatPaise(day?.closingPaise ?? 0)}',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: negative ? t.coral : t.muted,
                          ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatPaise(spent),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: t.ink,
                          fontFeatures: const [],
                        ),
                  ),
                  Text(
                    'spent today',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: t.faint,
                          fontSize: 8.5,
                        ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (budget != null && budget > 0) ...[
            Row(
              children: [
                Text(
                  overBudget ? 'Daily budget exceeded' : 'Daily budget',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: overBudget ? t.coral : t.muted,
                      ),
                ),
                const Spacer(),
                Text(
                  '${formatPaise(spent)} / ${formatPaise(budget)}',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: overBudget ? t.coral : t.muted,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            AnimatedBar(
              value: progress ?? 0,
              height: 7,
              color: overBudget ? t.coral : t.primary,
            ),
          ] else
            Row(
              children: [
                Icon(Icons.speed_rounded, size: 15, color: t.faint),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Set a daily budget in tour settings for a pace indicator.',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: t.faint,
                        ),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => TourFormScreen(tourId: tour.id),
                    ),
                  ),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, 28),
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                  ),
                  child: const Text('Set'),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _RecentSection extends StatelessWidget {
  const _RecentSection({required this.tour});
  final Tour tour;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final expenses = [...tour.expenses]
      ..sort((a, b) {
        final date = b.date.compareTo(a.date);
        if (date != 0) return date;
        return b.createdAt.compareTo(a.createdAt);
      });
    final recent = expenses.take(6).toList();
    final byDate = <String, List<Expense>>{};
    for (final item in recent) {
      byDate.putIfAbsent(item.date, () => []).add(item);
    }
    final dates = byDate.keys.toList()..sort((a, b) => b.compareTo(a));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeading(
          title: 'Recent expenses',
          subtitle: 'Grouped by date',
          actionLabel: 'View tour',
          onAction: () => openTour(context, tour.id),
        ),
        const SizedBox(height: 10),
        if (recent.isEmpty)
          SoftCard(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Icon(Icons.receipt_long_outlined, size: 22, color: t.faint),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'No expenses yet. Use a quick-add shortcut above.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: t.muted,
                        ),
                  ),
                ),
              ],
            ),
          )
        else
          SoftCard(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var d = 0; d < dates.length; d++) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
                    child: Row(
                      children: [
                        Text(
                          '${dayLabel(dates[d])} · ${formatDateShort(dates[d])}',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: t.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          formatPaise(
                            byDate[dates[d]]!.fold<int>(
                              0,
                              (s, e) => s + e.amountPaise - e.refundedPaise,
                            ),
                          ),
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: t.muted,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                  for (var index = 0; index < byDate[dates[d]]!.length; index++) ...[
                    _RecentTile(
                      expense: byDate[dates[d]]![index],
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ExpenseDetailScreen(
                            tourId: tour.id,
                            expenseId: byDate[dates[d]]![index].id,
                          ),
                        ),
                      ),
                    ),
                    if (index < byDate[dates[d]]!.length - 1 || d < dates.length - 1)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Divider(color: t.border, height: 1),
                      ),
                  ],
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _RecentTile extends StatelessWidget {
  const _RecentTile({required this.expense, required this.onTap});
  final Expense expense;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final net = expense.amountPaise - expense.refundedPaise;
    return Pressable(
      onTap: onTap,
      borderRadius: 16,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            CategoryOrb(category: expense.category, size: 38),
            const SizedBox(width: 11),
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
                  Text(
                    '${formatDateShort(expense.date)} · ${expense.category.label}'
                    '${expense.receipts.isEmpty ? ' · no receipt' : ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: expense.receipts.isEmpty ? t.amber : t.faint,
                          fontSize: 9,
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
                  formatPaise(net),
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: t.ink,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                if (expense.refundedPaise > 0)
                  Text(
                    '−${formatPaise(expense.refundedPaise)} refund',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: t.mint,
                          fontSize: 8,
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

class _CategoryInsights extends StatelessWidget {
  const _CategoryInsights({required this.tour});
  final Tour tour;

  @override
  Widget build(BuildContext context) {
    final categories = LedgerEngine.categories(tour).take(3).toList();
    final summary = LedgerEngine.tourSummary(tour);
    if (categories.isEmpty || summary.spentPaise <= 0) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeading(title: 'Where the money went'),
        const SizedBox(height: 10),
        SoftCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              for (var index = 0; index < categories.length; index++) ...[
                _InsightRow(
                  category: categories[index],
                  totalPaise: summary.spentPaise,
                ),
                if (index < categories.length - 1) const SizedBox(height: 12),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _InsightRow extends StatelessWidget {
  const _InsightRow({required this.category, required this.totalPaise});
  final CategoryLedger category;
  final int totalPaise;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final color = categoryColor(context, category.category);
    final fraction = totalPaise <= 0
        ? 0.0
        : (category.netPaise / totalPaise).clamp(0.0, 1.0);
    return Column(
      children: [
        Row(
          children: [
            Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.11),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(categoryIcon(category.category), size: 14, color: color),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                category.category.label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: t.ink,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
            Text(
              formatPaise(category.netPaise),
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: t.ink,
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(width: 7),
            SizedBox(
              width: 42,
              child: Text(
                '${(fraction * 100).toStringAsFixed(0)}%',
                textAlign: TextAlign.right,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: t.faint,
                      fontSize: 9,
                    ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        AnimatedBar(value: fraction, height: 5, color: color),
      ],
    );
  }
}

class _BackupNudge extends StatelessWidget {
  const _BackupNudge({required this.lastBackup, required this.onBackup});
  final DateTime? lastBackup;
  final VoidCallback onBackup;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return SoftCard(
      color: t.amberSoft.withValues(alpha: 0.55),
      borderColor: t.amber.withValues(alpha: 0.18),
      onTap: onBackup,
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: t.amber.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.cloud_off_rounded, size: 20, color: t.amber),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  lastBackup == null ? 'No backup yet' : 'Time for a backup',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: t.ink,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                Text(
                  lastBackup == null
                      ? 'Your data is only on this phone. Create a backup file.'
                      : 'Last backup ${dayLabel(isoDate(lastBackup!))}. Keep a recent copy safe.',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: t.muted,
                        fontSize: 9.5,
                      ),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, size: 19, color: t.amber),
        ],
      ),
    );
  }
}
