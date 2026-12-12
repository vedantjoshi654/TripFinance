import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/dates.dart';
import '../../core/ledger.dart';
import '../../core/money.dart';
import '../../models.dart';
import '../../theme/app_theme.dart';
import '../widgets/category_bits.dart';
import '../widgets/common.dart';
import '../widgets/receipt_bits.dart';
import 'expense_form_screen.dart';

class ExpenseDetailScreen extends StatelessWidget {
  const ExpenseDetailScreen({
    super.key,
    required this.tourId,
    required this.expenseId,
  });

  final String tourId;
  final String expenseId;

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final tour = controller.tourById(tourId);
    final expense = controller.expenseById(tourId, expenseId);
    if (tour == null || expense == null) {
      return const Scaffold(
        body: Center(child: Text('This expense no longer exists.')),
      );
    }
    final t = AppTokens.of(context);
    final refunded = LedgerEngine.refundedPaise(expense);
    final refundable = LedgerEngine.refundablePaise(expense);
    final net = expense.amountPaise - refunded;
    final receiptPaths = expense.receipts
        .map((receipt) => receipt.relativePath)
        .toList();

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              PageHeader(
                title: 'Expense',
                subtitle: formatDateLong(expense.date),
                trailing: AppIconButton(
                  icon: const Icon(Icons.more_horiz_rounded, size: 20),
                  tooltip: 'More actions',
                  onPressed: () => _showMenu(context, tour, expense),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                  children: [
                    _HeroCard(expense: expense, netPaise: net),
                    const SizedBox(height: 12),
                    SoftCard(
                      padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Details',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 8),
                          InfoRow(
                            label: 'Payment method',
                            value: expense.paymentMethod.label,
                            icon: Icons.payments_outlined,
                          ),
                          InfoRow(
                            label: 'Description',
                            value: expense.description.trim().isEmpty
                                ? 'Not added'
                                : expense.description,
                            icon: Icons.notes_rounded,
                          ),
                          InfoRow(
                            label: 'Merchant',
                            value: expense.merchant.trim().isEmpty
                                ? 'Not added'
                                : expense.merchant,
                            icon: Icons.storefront_outlined,
                          ),
                          InfoRow(
                            label: 'Bill / reference',
                            value: expense.billRef.trim().isEmpty
                                ? 'Not added'
                                : expense.billRef,
                            icon: Icons.confirmation_number_outlined,
                          ),
                          if (expense.time.isNotEmpty)
                            InfoRow(
                              label: 'Time',
                              value: formatTime(expense.time),
                              icon: Icons.schedule_rounded,
                            ),
                          if (expense.category.isConveyance)
                            InfoRow(
                              label: 'Route',
                              value: _routeLabel(expense),
                              icon: Icons.route_outlined,
                            ),
                          if (expense.notes.trim().isNotEmpty)
                            InfoRow(
                              label: 'Notes',
                              value: expense.notes,
                              icon: Icons.sticky_note_2_outlined,
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    SoftCard(
                      padding: const EdgeInsets.fromLTRB(18, 15, 18, 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.receipt_long_rounded,
                                size: 17,
                                color: t.muted,
                              ),
                              const SizedBox(width: 7),
                              Text(
                                'Receipts',
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                              const Spacer(),
                              Text(
                                expense.receiptLabel,
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(
                                      color: receiptPaths.isEmpty
                                          ? t.amber
                                          : t.mint,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          if (receiptPaths.isEmpty)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: t.amberSoft.withValues(alpha: 0.6),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.info_outline_rounded,
                                    size: 17,
                                    color: t.amber,
                                  ),
                                  const SizedBox(width: 9),
                                  Expanded(
                                    child: Text(
                                      'No receipt attached. This will be stated honestly in the PDF.',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(color: t.muted),
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else
                            ReceiptGrid(
                              paths: receiptPaths,
                              onOpen: (path) => openReceiptViewer(context, path),
                              size: 84,
                            ),
                          const SizedBox(height: 12),
                          GhostButton(
                            label: receiptPaths.isEmpty
                                ? 'Add a receipt'
                                : 'Manage receipts',
                            icon: Icons.add_photo_alternate_outlined,
                            onPressed: () => openExpenseForm(
                              context,
                              tourId: tourId,
                              expenseId: expenseId,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _RefundSection(
                      expense: expense,
                      refundedPaise: refunded,
                      refundablePaise: refundable,
                      onAdd: () => showRefundSheet(
                        context,
                        tour: tour,
                        expense: expense,
                      ),
                      onDelete: (refund) => _deleteRefund(
                        context,
                        tour,
                        expense,
                        refund,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: PrimaryButton(
                            label: 'Edit expense',
                            icon: Icons.edit_outlined,
                            variant: ButtonVariant.tonal,
                            onPressed: () => openExpenseForm(
                              context,
                              tourId: tourId,
                              expenseId: expenseId,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: PrimaryButton(
                            label: 'Delete',
                            icon: Icons.delete_outline_rounded,
                            variant: ButtonVariant.danger,
                            onPressed: () => _deleteExpense(context, tour, expense),
                          ),
                        ),
                      ],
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

  String _routeLabel(Expense expense) {
    final parts = [
      if (expense.fromLocation.trim().isNotEmpty) expense.fromLocation,
      if (expense.toLocation.trim().isNotEmpty) expense.toLocation,
    ];
    final route = parts.isEmpty ? 'Not added' : parts.join(' → ');
    final extras = [
      if (expense.transportMode.trim().isNotEmpty) expense.transportMode,
      if (expense.vehicleRef.trim().isNotEmpty) expense.vehicleRef,
    ];
    return extras.isEmpty ? route : '$route · ${extras.join(' · ')}';
  }

  Future<void> _showMenu(
    BuildContext context,
    Tour tour,
    Expense expense,
  ) async {
    final action = await showAppSheet<String>(
      context,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SheetHandle(),
            const SheetTitle(title: 'Expense actions'),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Edit expense'),
              onTap: () => Navigator.of(sheetContext).pop('edit'),
            ),
            ListTile(
              leading: const Icon(Icons.copy_all_outlined),
              title: const Text('Duplicate expense'),
              subtitle: const Text('Creates a copy dated today or tour end'),
              onTap: () => Navigator.of(sheetContext).pop('duplicate'),
            ),
            ListTile(
              leading: Icon(Icons.delete_outline_rounded, color: AppTokens.of(context).coral),
              title: Text(
                'Delete expense',
                style: TextStyle(color: AppTokens.of(context).coral),
              ),
              onTap: () => Navigator.of(sheetContext).pop('delete'),
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
    if (!context.mounted) return;
    if (action == 'edit') {
      await openExpenseForm(context, tourId: tourId, expenseId: expenseId);
  } else if (action == 'duplicate') {
      try {
        final copy = await AppScope.read(context).duplicateExpense(
          tour.id,
          expense.id,
          date: AppScope.read(context).defaultExpenseDate(tour),
        );
        if (!context.mounted) return;
        showAppSnack(
          context,
          'Expense duplicated. Open it to adjust if needed.',
          actionLabel: 'Open',
          onAction: () {
            openExpenseForm(context, tourId: tour.id, expenseId: copy.id);
          },
        );
      } catch (error) {
        if (!context.mounted) return;
        showAppSnack(context, '$error', error: true);
      }
    } else if (action == 'delete') {
      await _deleteExpense(context, tour, expense);
    }
  }

  Future<void> _deleteExpense(
    BuildContext context,
    Tour tour,
    Expense expense,
  ) async {
    if (expense.refunds.isNotEmpty) {
      await showConfirmDialog(
        context,
        title: 'Resolve linked refunds first',
        message:
            'This expense has ${expense.refunds.length} linked refund(s) totalling ${formatPaise(expense.refundedPaise)}. Remove those refunds below before deleting the expense.',
        confirmLabel: 'OK',
        cancelLabel: 'Close',
        icon: Icons.info_outline_rounded,
      );
      return;
    }
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete this expense?',
      message:
          '${expense.title} · ${formatPaise(expense.amountPaise)}\n\nThe expense and its receipt files will be removed. This cannot be undone.',
      confirmLabel: 'Delete',
      destructive: true,
      icon: Icons.delete_outline_rounded,
    );
    if (!confirmed || !context.mounted) return;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AppScope.read(context).deleteExpense(tour.id, expense.id);
      navigator.pop();
      messenger.showSnackBar(
        const SnackBar(content: Text('Expense deleted.')),
      );
    } catch (error) {
      if (!context.mounted) return;
      showAppSnack(context, '$error', error: true);
    }
  }

  Future<void> _deleteRefund(
    BuildContext context,
    Tour tour,
    Expense expense,
    Refund refund,
  ) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Remove this refund?',
      message:
          '${formatPaise(refund.amountPaise)} refunded on ${formatDateLong(refund.date)}.',
      confirmLabel: 'Remove',
      destructive: true,
      icon: Icons.undo_rounded,
    );
    if (!confirmed || !context.mounted) return;
    await AppScope.read(context).deleteRefund(tour.id, expense.id, refund.id);
    if (!context.mounted) return;
    showAppSnack(context, 'Refund removed.');
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.expense, required this.netPaise});

  final Expense expense;
  final int netPaise;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final color = categoryColor(context, expense.category);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: t.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CategoryOrb(category: expense.category, size: 46),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      expense.category.label,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: color,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      expense.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: t.muted,
                          ),
                    ),
                  ],
                ),
              ),
              StatusPill(
                label: expense.receipts.isEmpty ? 'NO RECEIPT' : 'RECEIPTED',
                color: expense.receipts.isEmpty ? t.amber : t.mint,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: 16),
          AmountText(
            paise: netPaise,
            style: Theme.of(context).textTheme.displaySmall?.copyWith(
                  fontSize: 36,
                  letterSpacing: -1.4,
                ),
          ),
          if (expense.refundedPaise > 0) ...[
            const SizedBox(height: 3),
            Text(
              'Gross ${formatPaise(expense.amountPaise)} · refunded ${formatPaise(expense.refundedPaise)}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: t.muted,
                  ),
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _Chip(
                icon: Icons.calendar_today_outlined,
                label: formatDateShort(expense.date),
              ),
              if (expense.time.isNotEmpty)
                _Chip(
                  icon: Icons.schedule_rounded,
                  label: formatTime(expense.time),
                ),
              _Chip(
                icon: Icons.payments_outlined,
                label: expense.paymentMethod.label,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: t.surfaceRaised,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: t.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: t.faint),
          const SizedBox(width: 5),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: t.muted,
                  fontSize: 9.5,
                ),
          ),
        ],
      ),
    );
  }
}

class _RefundSection extends StatelessWidget {
  const _RefundSection({
    required this.expense,
    required this.refundedPaise,
    required this.refundablePaise,
    required this.onAdd,
    required this.onDelete,
  });

  final Expense expense;
  final int refundedPaise;
  final int refundablePaise;
  final VoidCallback onAdd;
  final ValueChanged<Refund> onDelete;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return SoftCard(
      padding: const EdgeInsets.fromLTRB(18, 15, 18, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.currency_exchange_rounded, size: 17, color: t.muted),
              const SizedBox(width: 7),
              Text('Refunds', style: Theme.of(context).textTheme.titleSmall),
              const Spacer(),
              if (refundedPaise > 0)
                StatusPill(
                  label: formatPaise(refundedPaise),
                  color: t.mint,
                  compact: true,
                ),
            ],
          ),
          if (expense.refunds.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(
                'No refunds recorded for this expense.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: t.muted,
                    ),
              ),
            )
          else
            ...expense.refunds.map(
              (refund) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: t.mintSoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.south_west_rounded,
                        size: 16,
                        color: t.mint,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            formatPaise(-refund.amountPaise),
                            style: Theme.of(context)
                                .textTheme
                                .labelMedium
                                ?.copyWith(
                                  color: t.mint,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          Text(
                            '${formatDateLong(refund.date)}'
                            '${refund.reason.trim().isEmpty ? '' : ' · ${refund.reason}'}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: t.muted, fontSize: 10.5),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () => onDelete(refund),
                      style: TextButton.styleFrom(
                        foregroundColor: t.coral,
                        minimumSize: const Size(0, 32),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      child: const Text('Remove'),
                    ),
                  ],
                ),
              ),
            ),
          if (expense.refunds.isNotEmpty) ...[
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: expense.amountPaise == 0
                    ? 0
                    : (refundedPaise / expense.amountPaise).clamp(0.0, 1.0),
                minHeight: 5,
                backgroundColor: t.canvasAlt,
                valueColor: AlwaysStoppedAnimation(t.mint),
              ),
            ),
            const SizedBox(height: 5),
            Text(
              '${formatPaise(refundablePaise)} still refundable',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: t.faint,
                  ),
            ),
          ],
          if (refundablePaise > 0) ...[
            const SizedBox(height: 6),
            GhostButton(
              label: 'Add a refund',
              icon: Icons.add_rounded,
              onPressed: onAdd,
            ),
          ],
        ],
      ),
    );
  }
}

Future<void> showRefundSheet(
  BuildContext context, {
  required Tour tour,
  required Expense expense,
}) async {
  await showAppSheet(
    context,
    builder: (_) => _RefundSheet(tour: tour, expense: expense),
  );
}

class _RefundSheet extends StatefulWidget {
  const _RefundSheet({required this.tour, required this.expense});
  final Tour tour;
  final Expense expense;

  @override
  State<_RefundSheet> createState() => _RefundSheetState();
}

class _RefundSheetState extends State<_RefundSheet> {
  final _amount = TextEditingController();
  final _reason = TextEditingController();
  late String _date = widget.expense.date;
  late final _dateText = TextEditingController(text: formatDateLong(_date));
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _reason.dispose();
    _dateText.dispose();
    super.dispose();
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
    try {
      await AppScope.read(context).addRefund(
        tourId: widget.tour.id,
        expenseId: widget.expense.id,
        amountPaise: amount,
        date: _date,
        reason: _reason.text.trim(),
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      showAppSnack(context, 'Refund recorded.');
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = '$error';
      });
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: parseIsoDate(_date),
      firstDate: parseIsoDate(widget.expense.date),
      lastDate: DateTime(2100),
      helpText: 'Refund date',
    );
    if (picked != null) {
      setState(() {
        _date = isoDate(picked);
        _dateText.text = formatDateLong(_date);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final remaining = LedgerEngine.refundablePaise(widget.expense);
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
              const SheetTitle(
                title: 'Record a refund',
                subtitle: 'A refund reduces the net cost of this expense.',
              ),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: t.mintSoft.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline_rounded, size: 17, color: t.mint),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Up to ${formatPaise(remaining)} can still be refunded on this expense.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: t.muted,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              FieldLabel('Refund amount'),
              TextField(
                controller: _amount,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: Theme.of(context).textTheme.headlineSmall,
                decoration: InputDecoration(
                  prefixText: '₹ ',
                  hintText: formatPaise(remaining, symbol: false),
                  errorText: _error,
                ),
              ),
              const SizedBox(height: 14),
              FieldLabel('Refund date'),
              TextField(
                controller: _dateText,
                readOnly: true,
                onTap: _pickDate,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.event_rounded, size: 19),
                  suffixIcon: Icon(Icons.expand_more_rounded),
                ),
              ),
              const SizedBox(height: 14),
              FieldLabel('Reason', optional: true),
              TextField(
                controller: _reason,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: 'Billing correction, cancelled booking…',
                ),
              ),
              const SizedBox(height: 20),
              PrimaryButton(
                label: 'Save refund',
                icon: Icons.check_rounded,
                loading: _saving,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
