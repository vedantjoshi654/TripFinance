import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../app_scope.dart';
import '../../core/dates.dart';
import '../../core/money.dart';
import '../../models.dart';
import '../../theme/app_theme.dart';
import '../screens/expense_form_screen.dart';
import 'category_bits.dart';
import 'common.dart';

Future<Expense?> showQuickAdd(
  BuildContext context, {
  required Tour tour,
  ExpenseCategory? category,
  String? date,
}) {
  return showAppSheet<Expense>(
    context,
    builder: (_) => _QuickAddSheet(
      tourId: tour.id,
      initialCategory: category ?? ExpenseCategory.water,
      initialDate: date,
    ),
  );
}

Future<void> quickAddAndFeedback(
  BuildContext context, {
  required Tour tour,
  ExpenseCategory? category,
  String? date,
}) async {
  final expense = await showQuickAdd(
    context,
    tour: tour,
    category: category,
    date: date,
  );
  if (!context.mounted || expense == null) return;
  showAppSnack(
    context,
    'Saved ${expense.category.label} · ${formatPaise(expense.amountPaise)}',
    actionLabel: 'Details',
    onAction: () => openExpenseForm(
      context,
      tourId: tour.id,
      expenseId: expense.id,
    ),
  );
}

class _QuickAddSheet extends StatefulWidget {
  const _QuickAddSheet({
    required this.tourId,
    required this.initialCategory,
    this.initialDate,
  });

  final String tourId;
  final ExpenseCategory initialCategory;
  final String? initialDate;

  @override
  State<_QuickAddSheet> createState() => _QuickAddSheetState();
}

class _QuickAddSheetState extends State<_QuickAddSheet> {
  late ExpenseCategory _category = widget.initialCategory;
  late final List<ExpenseCategory> _categories;
  late String _date;
  late PaymentMethod _method;
  late final String _draftId = newId();
  final _noteController = TextEditingController();
  String _raw = '';
  bool _saving = false;
  final List<XFile> _photos = [];
  final ImagePicker _picker = ImagePicker();

  Tour get _tour => AppScope.read(context).tourById(widget.tourId)!;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    final controller = AppScope.readOrNull(context);
    final tour = controller?.tourById(widget.tourId);
    _method = controller?.settings.defaultPaymentMethod ?? PaymentMethod.cash;
    _date = widget.initialDate ??
        (controller != null && tour != null
            ? controller.defaultExpenseDate(tour)
            : todayIso());
    final favorites = (controller?.settings.favoriteCategories ?? const <String>[])
        .map(ExpenseCategory.fromCode)
        .where((category) => category != ExpenseCategory.other)
        .toList(growable: false);
    _categories = [
      _category,
      ...favorites.where((category) => category != _category),
      ...ExpenseCategory.values.where(
        (category) => category != _category && !favorites.contains(category),
      ),
    ];
  }

  String get _displayAmount {
    if (_raw.isEmpty) return '0';
    return _raw;
  }

  int? get _parsed {
    try {
      return _raw.isEmpty ? null : parseMoneyToPaise(_raw);
    } catch (_) {
      return null;
    }
  }

  void _key(String value) {
    setState(() {
      if (value == 'back') {
        if (_raw.isNotEmpty) _raw = _raw.substring(0, _raw.length - 1);
        return;
      }
      if (value == '.') {
        if (_raw.contains('.')) return;
        _raw = _raw.isEmpty ? '0.' : '$_raw.';
        return;
      }
      if (_raw.contains('.')) {
        final decimals = _raw.split('.').last;
        if (decimals.length >= 2) return;
      }
      if (_raw.replaceAll('.', '').length >= 9) return;
      _raw += value;
    });
    hapticTap(context);
  }

  void _quickAmount(int rupees) {
    setState(() => _raw = '$rupees');
    hapticTap(context);
  }

  Future<void> _pick(ImageSource source) async {
    try {
      final image = await _picker.pickImage(
        source: source,
        imageQuality: 88,
        maxWidth: 2400,
      );
      if (image == null) return;
      setState(() => _photos.add(image));
    } catch (_) {
      if (!mounted) return;
      showAppSnack(
        context,
        'Could not open the ${source == ImageSource.camera ? 'camera' : 'gallery'}. You can still save without a photo.',
        error: true,
      );
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    final amount = _parsed;
    if (amount == null) {
      showAppSnack(context, 'Enter an amount greater than ₹0.00.', error: true);
      return;
    }
    final controller = AppScope.read(context);
    var extendTour = false;
    if (!isWithin(_date, _tour.startDate, _tour.endDate)) {
      final action = await showConfirmDialog(
        context,
        title: 'Date outside tour range',
        message:
            '${formatDateLong(_date)} is outside ${_tour.dateRangeLabel}. Extend the tour dates to include this expense?',
        confirmLabel: 'Extend tour & save',
        cancelLabel: 'Change date',
        icon: Icons.date_range_rounded,
      );
      if (!mounted || !action) return;
      extendTour = true;
    }
    setState(() => _saving = true);
    try {
      final expense = await controller.addExpense(
        tourId: _tour.id,
        extendTourDates: extendTour,
        expense: Expense(
          id: _draftId,
          date: _date,
          time: nowTimeIso(),
          category: _category,
          amountPaise: amount,
          description: _noteController.text.trim(),
          paymentMethod: _method,
        ),
        attachments: _photos,
      );
      if (!mounted) return;
      Navigator.of(context).pop(expense);
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      showAppSnack(context, '$error', error: true);
    }
  }

  Future<void> _pickDate() async {
    final first = parseIsoDate(_tour.startDate);
    final last = parseIsoDate(_tour.endDate);
    final picked = await showDatePicker(
      context: context,
      initialDate: parseIsoDate(_date),
      firstDate: DateTime(first.year - 1),
      lastDate: DateTime(last.year + 1),
      helpText: 'Expense date',
    );
    if (picked != null) setState(() => _date = isoDate(picked));
  }

  List<int> _presetRupees(ExpenseCategory category) {
    return switch (category) {
      ExpenseCategory.water ||
      ExpenseCategory.teaSnacks ||
      ExpenseCategory.drinks ||
      ExpenseCategory.parkingToll => const [10, 20, 30, 50, 100],
      ExpenseCategory.breakfast ||
      ExpenseCategory.lunch ||
      ExpenseCategory.dinner ||
      ExpenseCategory.localConveyance => const [50, 100, 150, 250, 500],
      _ => const [250, 500, 1000, 2000, 5000],
    };
  }

  int? _lastUsedPaise(ExpenseCategory category) {
    final matches = _tour.expenses
        .where((e) => e.category == category)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return matches.isEmpty ? null : matches.first.amountPaise;
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final maxHeight = MediaQuery.sizeOf(context).height * 0.9;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SheetHandle(),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 14, 0),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Quick add',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${formatDateLong(_date)} · ${_tour.primaryLabel}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: t.muted,
                            ),
                      ),
                    ],
                  ),
                ),
                AppIconButton(
                  icon: const Icon(Icons.close_rounded, size: 20),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _AmountPanel(
                    amount: _displayAmount,
                    valid: _parsed != null,
                    category: _category,
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        if (_lastUsedPaise(_category) case final lastPaise?) ...[
                          Padding(
                            padding: const EdgeInsets.only(right: 7),
                            child: SizedBox(
                              width: 96,
                              child: _QuickChip(
                                label: 'Last ${formatPaise(lastPaise).replaceAll('.00', '')}',
                                onTap: () {
                                  final plain = formatPaise(lastPaise, symbol: false)
                                      .replaceAll(',', '');
                                  setState(() =>
                                      _raw = plain.endsWith('.00')
                                          ? plain.substring(0, plain.length - 3)
                                          : plain);
                                  hapticTap(context);
                                },
                              ),
                            ),
                          ),
                        ],
                        for (final amount in _presetRupees(_category)) ...[
                          SizedBox(
                            width: 64,
                            child: _QuickChip(
                              label: '₹$amount',
                              onTap: () => _quickAmount(amount),
                            ),
                          ),
                          const SizedBox(width: 7),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _noteController,
                    textCapitalization: TextCapitalization.sentences,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: t.ink,
                        ),
                    decoration: const InputDecoration(
                      hintText: 'Optional note (e.g. 2 water bottles, chai & samosa)',
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 11,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Text(
                        'Category',
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              color: t.muted,
                            ),
                      ),
                      const Spacer(),
                      Text(
                        _category.label,
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              color: t.primary,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 38,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _categories.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 7),
                      itemBuilder: (context, index) {
                        final category = _categories[index];
                        final selected = category == _category;
                        return Pressable(
                          onTap: () => setState(() => _category = category),
                          borderRadius: 20,
                          child: AnimatedContainer(
                            duration: AppMotion.fast,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: selected
                                  ? categoryColor(context, category)
                                  : t.surfaceRaised,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: selected
                                    ? categoryColor(context, category)
                                    : t.border,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  categoryIcon(category),
                                  size: 15,
                                  color: selected ? Colors.white : t.muted,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  category.label,
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(
                                        color: selected ? Colors.white : t.muted,
                                        fontWeight: FontWeight.w600,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _MiniAction(
                          icon: Icons.event_rounded,
                          label: formatDateShort(_date),
                          onTap: _pickDate,
                        ),
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: _MiniAction(
                          icon: Icons.payments_outlined,
                          label: _method.label,
                          onTap: _cycleMethod,
                        ),
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: _MiniAction(
                          icon: Icons.photo_camera_outlined,
                          label: _photos.isEmpty
                              ? 'Add photo'
                              : '${_photos.length} photo${_photos.length == 1 ? '' : 's'}',
                          onTap: () => _pick(ImageSource.camera),
                        ),
                      ),
                    ],
                  ),
                  if (_photos.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        for (final photo in _photos)
                          Padding(
                            padding: const EdgeInsets.only(right: 7),
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: Image.file(
                                    File(photo.path),
                                    width: 54,
                                    height: 54,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => Container(
                                      width: 54,
                                      height: 54,
                                      color: t.canvasAlt,
                                      child: const Icon(Icons.broken_image_outlined, size: 20),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  top: -5,
                                  right: -5,
                                  child: GestureDetector(
                                    onTap: () =>
                                        setState(() => _photos.remove(photo)),
                                    child: Container(
                                      width: 19,
                                      height: 19,
                                      decoration: BoxDecoration(
                                        color: t.ink,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        Icons.close_rounded,
                                        size: 12,
                                        color: t.surface,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              onPressed: () => _pick(ImageSource.gallery),
                              icon: const Icon(Icons.add_photo_alternate_outlined, size: 17),
                              label: const Text('Gallery'),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 14),
                  _Keypad(onKey: _key),
                ],
              ),
            ),
          ),
          Container(
            padding: EdgeInsets.fromLTRB(
              20,
              10,
              20,
              14 + MediaQuery.paddingOf(context).bottom * 0.4,
            ),
            decoration: BoxDecoration(
              color: t.surface,
              border: Border(top: BorderSide(color: t.border)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: PrimaryButton(
                    label: _saving
                        ? 'Saving…'
                        : (_parsed != null
                            ? 'Save ${formatPaise(_parsed!)}'
                            : 'Save expense'),
                    icon: Icons.check_rounded,
                    loading: _saving,
                    onPressed: _saving ? null : _save,
                  ),
                ),
                const SizedBox(width: 10),
                AppIconButton(
                  icon: const Icon(Icons.edit_note_rounded, size: 22),
                  tooltip: 'Full manual form',
                  onPressed: () async {
                    final navigator = Navigator.of(context);
                    final tour = _tour;
                    final raw = _raw;
                    final method = _method;
                    final note = _noteController.text.trim();
                    final photos = [..._photos];
                    navigator.pop();
                    await navigator.push(
                      MaterialPageRoute(
                        builder: (_) => ExpenseFormScreen(
                          tourId: tour.id,
                          initialCategory: _category,
                          initialDate: _date,
                          initialAmountText: raw,
                          initialMethod: method,
                          initialDescription: note,
                          initialPhotos: photos,
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _cycleMethod() {
    final methods = PaymentMethod.values;
    final index = methods.indexOf(_method);
    setState(() => _method = methods[(index + 1) % methods.length]);
    hapticTap(context);
  }

}

class _AmountPanel extends StatelessWidget {
  const _AmountPanel({
    required this.amount,
    required this.valid,
    required this.category,
  });

  final String amount;
  final bool valid;
  final ExpenseCategory category;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: t.isDark
              ? [t.surfaceRaised, t.surfaceRaised.withValues(alpha: 0.6)]
              : [const Color(0xFFF4F9FF), const Color(0xFFEDF5FE)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: t.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: categoryColor(context, category),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                'AMOUNT',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: t.muted,
                      letterSpacing: 1,
                      fontSize: 9,
                    ),
              ),
              const Spacer(),
              Text(
                'INR · ₹',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: t.faint,
                      letterSpacing: 0.4,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '₹',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: t.faint,
                        fontWeight: FontWeight.w500,
                      ),
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    amount,
                    maxLines: 1,
                    style: Theme.of(context).textTheme.displaySmall?.copyWith(
                          fontFamily: 'InterDisplay',
                          fontSize: 46,
                          letterSpacing: -2,
                          color: valid ? t.ink : t.faint,
                        ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickChip extends StatelessWidget {
  const _QuickChip({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Pressable(
      onTap: onTap,
      borderRadius: 11,
      child: Container(
        height: 34,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: t.surfaceRaised,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: t.border),
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: t.muted,
                fontWeight: FontWeight.w600,
              ),
        ),
      ),
    );
  }
}

class _MiniAction extends StatelessWidget {
  const _MiniAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Pressable(
      onTap: onTap,
      borderRadius: 12,
      child: Container(
        height: 42,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: t.surfaceRaised,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: t.border),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 15, color: t.muted),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: t.ink,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Keypad extends StatelessWidget {
  const _Keypad({required this.onKey});
  final ValueChanged<String> onKey;

  @override
  Widget build(BuildContext context) {
    const rows = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['.', '0', 'back'],
    ];
    return Column(
      children: [
        for (var rowIndex = 0; rowIndex < rows.length; rowIndex++) ...[
          Row(
            children: [
              for (var index = 0; index < rows[rowIndex].length; index++) ...[
                Expanded(
                  child: _Key(
                    value: rows[rowIndex][index],
                    onTap: onKey,
                  ),
                ),
                if (index < 2) const SizedBox(width: 8),
              ],
            ],
          ),
          if (rowIndex < rows.length - 1) const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({required this.value, required this.onTap});
  final String value;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final isBack = value == 'back';
    return Pressable(
      onTap: () => onTap(value),
      borderRadius: 14,
      child: Container(
        height: 46,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isBack ? t.canvasAlt : t.surfaceRaised,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: t.border),
        ),
        child: isBack
            ? Icon(Icons.backspace_outlined, size: 19, color: t.muted)
            : Text(
                value,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontFamily: 'InterDisplay',
                      fontWeight: FontWeight.w600,
                      color: value == '.' ? t.muted : t.ink,
                    ),
              ),
      ),
    );
  }
}
