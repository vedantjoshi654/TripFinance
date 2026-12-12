import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../app_scope.dart';
import '../../core/dates.dart';
import '../../core/money.dart';
import '../../models.dart';
import '../../theme/app_theme.dart';
import '../widgets/category_bits.dart';
import '../widgets/common.dart';
import '../widgets/receipt_bits.dart';

Future<void> openExpenseForm(
  BuildContext context, {
  required String tourId,
  String? expenseId,
}) async {
  await Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => ExpenseFormScreen(
        tourId: tourId,
        expenseId: expenseId,
      ),
    ),
  );
}

class ExpenseFormScreen extends StatefulWidget {
  const ExpenseFormScreen({
    super.key,
    required this.tourId,
    this.expenseId,
    this.initialCategory,
    this.initialDate,
    this.initialAmountText,
    this.initialMethod,
    this.initialDescription,
    this.initialPhotos = const [],
  });

  final String tourId;
  final String? expenseId;
  final ExpenseCategory? initialCategory;
  final String? initialDate;
  final String? initialAmountText;
  final PaymentMethod? initialMethod;
  final String? initialDescription;
  final List<XFile> initialPhotos;

  @override
  State<ExpenseFormScreen> createState() => _ExpenseFormScreenState();
}

class _ExpenseFormScreenState extends State<ExpenseFormScreen> {
  final _amount = TextEditingController();
  final _description = TextEditingController();
  final _merchant = TextEditingController();
  final _bill = TextEditingController();
  final _notes = TextEditingController();
  final _from = TextEditingController();
  final _to = TextEditingController();
  final _transport = TextEditingController();
  final _vehicle = TextEditingController();
  final _picker = ImagePicker();

  late final String _draftId;
  late ExpenseCategory _category;
  late PaymentMethod _method;
  late String _date;
  late String _time;
  final List<Receipt> _existingReceipts = [];
  final Set<String> _removedPaths = {};
  final List<XFile> _newPhotos = [];
  bool _saving = false;
  bool _dirty = false;
  String? _amountError;
  Tour? _tour;

  bool get _editing => widget.expenseId != null;

  @override
  void initState() {
    super.initState();
    final controller = AppScope.readOrNull(context);
    _tour = controller?.tourById(widget.tourId);
    final tour = _tour;
    final existing = widget.expenseId == null
        ? null
        : controller?.expenseById(widget.tourId, widget.expenseId!);
    _draftId = widget.expenseId ?? newId();
    _category = existing?.category ??
        widget.initialCategory ??
        ExpenseCategory.water;
    _method = existing?.paymentMethod ??
        widget.initialMethod ??
        controller?.settings.defaultPaymentMethod ??
        PaymentMethod.cash;
    _date = existing?.date ??
        widget.initialDate ??
        (tour == null
            ? todayIso()
            : controller!.defaultExpenseDate(tour));
    _time = existing?.time ?? nowTimeIso();
    if (existing != null) {
      _amount.text = formatPaise(existing.amountPaise, symbol: false)
          .replaceAll(',', '');
      _description.text = existing.description;
      _merchant.text = existing.merchant;
      _bill.text = existing.billRef;
      _notes.text = existing.notes;
      _from.text = existing.fromLocation;
      _to.text = existing.toLocation;
      _transport.text = existing.transportMode;
      _vehicle.text = existing.vehicleRef;
      _existingReceipts.addAll(existing.receipts);
    } else {
      if (widget.initialAmountText != null &&
          widget.initialAmountText!.isNotEmpty) {
        _amount.text = widget.initialAmountText!;
        _dirty = true;
      }
      if (widget.initialDescription != null &&
          widget.initialDescription!.isNotEmpty) {
        _description.text = widget.initialDescription!;
        _dirty = true;
      }
      if (widget.initialPhotos.isNotEmpty) {
        _newPhotos.addAll(widget.initialPhotos);
        _dirty = true;
      }
      _maybeRestoreDraft();
    }
    for (final c in [
      _amount,
      _description,
      _merchant,
      _bill,
      _notes,
      _from,
      _to,
      _transport,
      _vehicle,
    ]) {
      c.addListener(_onFormChanged);
    }
  }

  void _onFormChanged() {
    _dirty = true;
    if (!_editing) {
      AppScope.readOrNull(context)?.saveExpenseDraft({
        'tourId': widget.tourId,
        'amount': _amount.text,
        'category': _category.code,
        'date': _date,
        'time': _time,
        'method': _method.code,
        'description': _description.text,
        'merchant': _merchant.text,
        'bill': _bill.text,
        'notes': _notes.text,
        'from': _from.text,
        'to': _to.text,
        'transport': _transport.text,
        'vehicle': _vehicle.text,
      });
    }
  }

  Future<void> _maybeRestoreDraft() async {
    if (widget.initialAmountText != null || widget.initialDescription != null) {
      return;
    }
    final controller = AppScope.readOrNull(context);
    if (controller == null) return;
    final draft = await controller.loadExpenseDraft();
    if (!mounted || draft == null || draft['tourId'] != widget.tourId) return;
    final hasContent =
        ('${draft['amount'] ?? ''}'.trim().isNotEmpty) ||
        ('${draft['description'] ?? ''}'.trim().isNotEmpty) ||
        ('${draft['merchant'] ?? ''}'.trim().isNotEmpty);
    if (!hasContent) return;
    final restore = await showConfirmDialog(
      context,
      title: 'Restore unsaved draft?',
      message:
          'You have an unsaved expense draft for ${draft['amount']?.toString().isNotEmpty == true ? '₹${draft['amount']}' : 'this tour'}.',
      confirmLabel: 'Restore draft',
      cancelLabel: 'Discard',
      icon: Icons.restore_page_outlined,
    );
    if (!mounted) return;
    if (!restore) {
      await controller.clearExpenseDraft();
      return;
    }
    setState(() {
      _amount.text = '${draft['amount'] ?? ''}';
      _category = ExpenseCategory.fromCode(draft['category'] as String?);
      _date = (draft['date'] as String?) ?? _date;
      _time = (draft['time'] as String?) ?? _time;
      _method = PaymentMethod.fromCode(draft['method'] as String?);
      _description.text = '${draft['description'] ?? ''}';
      _merchant.text = '${draft['merchant'] ?? ''}';
      _bill.text = '${draft['bill'] ?? ''}';
      _notes.text = '${draft['notes'] ?? ''}';
      _from.text = '${draft['from'] ?? ''}';
      _to.text = '${draft['to'] ?? ''}';
      _transport.text = '${draft['transport'] ?? ''}';
      _vehicle.text = '${draft['vehicle'] ?? ''}';
      _dirty = true;
    });
  }

  @override
  void dispose() {
    for (final controller in [
      _amount,
      _description,
      _merchant,
      _bill,
      _notes,
      _from,
      _to,
      _transport,
      _vehicle,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final int amount;
    try {
      amount = parseMoneyToPaise(_amount.text);
    } on MoneyParseException catch (error) {
      setState(() => _amountError = error.message);
      return;
    }
    final tour = _tour!;
    var extendTour = false;
    if (!isWithin(_date, tour.startDate, tour.endDate)) {
      final confirmExtend = await showConfirmDialog(
        context,
        title: 'Date outside tour range',
        message:
            '${formatDateLong(_date)} is outside ${tour.dateRangeLabel}. Extend the tour dates to include this expense?',
        confirmLabel: 'Extend tour & save',
        cancelLabel: 'Correct date',
        icon: Icons.date_range_rounded,
      );
      if (!mounted || !confirmExtend) return;
      extendTour = true;
    }
    setState(() {
      _saving = true;
      _amountError = null;
    });
    final controller = AppScope.read(context);
    final expense = Expense(
      id: _draftId,
      date: _date,
      time: _time,
      category: _category,
      amountPaise: amount,
      description: _description.text.trim(),
      merchant: _merchant.text.trim(),
      paymentMethod: _method,
      billRef: _bill.text.trim(),
      notes: _notes.text.trim(),
      fromLocation: _category.isConveyance ? _from.text.trim() : '',
      toLocation: _category.isConveyance ? _to.text.trim() : '',
      transportMode: _category.isConveyance ? _transport.text.trim() : '',
      vehicleRef: _category.isConveyance ? _vehicle.text.trim() : '',
      receipts: _existingReceipts
          .where((receipt) => !_removedPaths.contains(receipt.relativePath))
          .toList(),
    );
    try {
      if (_editing) {
        await controller.updateExpense(
          tourId: widget.tourId,
          expenseId: widget.expenseId!,
          updated: expense,
          newReceipts: _newPhotos,
          removedReceiptPaths: _removedPaths,
          extendTourDates: extendTour,
        );
      } else {
        await controller.addExpense(
          tourId: widget.tourId,
          expense: expense,
          attachments: _newPhotos,
          extendTourDates: extendTour,
        );
        await controller.clearExpenseDraft();
      }
      if (!mounted) return;
      _dirty = false;
      Navigator.of(context).pop(true);
      showAppSnack(
        context,
        _editing ? 'Saved expense changes.' : 'Saved ${expense.category.label} · ${formatPaise(expense.amountPaise)}.',
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      showAppSnack(context, '$error', error: true);
    }
  }

  Future<void> _pickDate() async {
    final tour = _tour;
    if (tour == null) return;
    final first = parseIsoDate(tour.startDate);
    final last = parseIsoDate(tour.endDate);
    final picked = await showDatePicker(
      context: context,
      initialDate: parseIsoDate(_date),
      firstDate: DateTime(first.year - 1),
      lastDate: DateTime(last.year + 1),
      helpText: 'Expense date',
    );
    if (picked != null) {
      setState(() {
        _date = isoDate(picked);
        _dirty = true;
      });
    }
  }

  Future<void> _pickTime() async {
    final parts = _time.split(':');
    final initial = TimeOfDay(
      hour: int.tryParse(parts.first) ?? 9,
      minute: parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0,
    );
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
      helpText: 'Expense time',
    );
    if (picked != null) {
      setState(() {
        _time =
            '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      });
    }
  }

  Future<void> _addPhotos(ImageSource source) async {
    try {
      if (source == ImageSource.camera) {
        final image = await _picker.pickImage(
          source: ImageSource.camera,
          imageQuality: 88,
          maxWidth: 2400,
        );
        if (image == null) return;
        setState(() => _newPhotos.add(image));
      } else {
        final images = await _picker.pickMultiImage(
          imageQuality: 88,
          maxWidth: 2400,
        );
        if (images.isEmpty) return;
        setState(() => _newPhotos.addAll(images));
      }
    } catch (_) {
      if (!mounted) return;
      showAppSnack(
        context,
        'That source is unavailable. You can still save this expense without a new photo.',
        error: true,
      );
    }
  }

  Future<void> _addFiles() async {
    try {
      final result = await FilePicker.pickFiles(type: FileType.image);
      if (result.isEmpty) return;
      final picked = <XFile>[];
      for (final file in result) {
        final path = file.path;
        if (path != null && File(path).existsSync()) {
          picked.add(XFile(path, name: file.name));
        }
      }
      if (picked.isNotEmpty) setState(() => _newPhotos.addAll(picked));
    } catch (_) {
      if (!mounted) return;
      showAppSnack(context, 'Could not open the file picker.', error: true);
    }
  }

  Future<void> _showAddReceiptSheet() async {
    await showAppSheet(
      context,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SheetHandle(),
            const SheetTitle(
              title: 'Attach a receipt',
              subtitle: 'Images are copied into private app storage.',
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take a photo'),
              subtitle: const Text('Camera',
                  style: TextStyle(fontSize: 11)),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _addPhotos(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              subtitle: const Text('Photos', style: TextStyle(fontSize: 11)),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _addPhotos(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.folder_open_rounded),
              title: const Text('Browse files'),
              subtitle: const Text('JPG, PNG, WEBP, GIF, HEIC',
                  style: TextStyle(fontSize: 11)),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _addFiles();
              },
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  int get _receiptCount =>
      _existingReceipts.where((r) => !_removedPaths.contains(r.relativePath)).length +
      _newPhotos.length;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    if (_tour == null) {
      return const Scaffold(
        body: Center(child: Text('This tour no longer exists.')),
      );
    }
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final discard = await showConfirmDialog(
          context,
          title: 'Discard unsaved changes?',
          message: 'Your entered fields will not be saved to this tour.',
          confirmLabel: 'Discard',
          cancelLabel: 'Keep editing',
          destructive: true,
          icon: Icons.warning_amber_rounded,
        );
        if (discard && context.mounted) {
          if (!_editing) {
            await AppScope.readOrNull(context)?.clearExpenseDraft();
          }
          if (!context.mounted) return;
          _dirty = false;
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              PageHeader(
                title: _editing ? 'Edit expense' : 'New expense',
                subtitle: _tour!.primaryLabel,
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  children: [
                    SoftCard(
                      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FieldLabel('Amount'),
                          TextField(
                            controller: _amount,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            autofocus: !_editing,
                            style: Theme.of(context)
                                .textTheme
                                .displaySmall
                                ?.copyWith(letterSpacing: -1.2),
                            decoration: InputDecoration(
                              prefixText: '₹ ',
                              prefixStyle: Theme.of(context)
                                  .textTheme
                                  .headlineMedium
                                  ?.copyWith(color: t.faint),
                              hintText: '0.00',
                              errorText: _amountError,
                            ),
                            onChanged: (_) {
                              if (_amountError != null) {
                                setState(() => _amountError = null);
                              }
                            },
                          ),
                          const SizedBox(height: 16),
                          FieldLabel('Category'),
                          Wrap(
                            spacing: 7,
                            runSpacing: 7,
                            children: [
                              for (final category in ExpenseCategory.values)
                                _CategoryChoice(
                                  category: category,
                                  selected: category == _category,
                                  onTap: () => setState(() => _category = category),
                                ),
                            ],
                          ),
                          if (_category.isConveyance) ...[
                            const SizedBox(height: 16),
                            Container(
                              padding: const EdgeInsets.all(13),
                              decoration: BoxDecoration(
                                color: t.primary.withValues(alpha: 0.05),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: t.primary.withValues(alpha: 0.12),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.route_outlined,
                                        size: 16,
                                        color: t.primary,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        'Conveyance details',
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelMedium
                                            ?.copyWith(color: t.primary),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _SmallField(
                                          controller: _from,
                                          hint: 'From',
                                          icon: Icons.trip_origin_rounded,
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                        ),
                                        child: Icon(
                                          Icons.arrow_forward_rounded,
                                          size: 16,
                                          color: t.faint,
                                        ),
                                      ),
                                      Expanded(
                                        child: _SmallField(
                                          controller: _to,
                                          hint: 'To',
                                          icon: Icons.place_outlined,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _SmallField(
                                          controller: _transport,
                                          hint: 'Mode (auto, taxi…)',
                                          icon: Icons.commute_outlined,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: _SmallField(
                                          controller: _vehicle,
                                          hint: 'Vehicle / PNR',
                                          icon: Icons.confirmation_number_outlined,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _Section(
                      title: 'When & how',
                      icon: Icons.schedule_rounded,
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: _TapField(
                                  label: 'Date',
                                  value: formatDateLong(_date),
                                  icon: Icons.event_rounded,
                                  onTap: _pickDate,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _TapField(
                                  label: 'Time',
                                  value: formatTime(_time),
                                  icon: Icons.access_time_rounded,
                                  onTap: _pickTime,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          FieldLabel('Payment method'),
                          Wrap(
                            spacing: 7,
                            runSpacing: 7,
                            children: [
                              for (final method in PaymentMethod.values)
                                _SimpleChoice(
                                  label: method.label,
                                  selected: method == _method,
                                  onTap: () => setState(() => _method = method),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _Section(
                      title: 'Details',
                      icon: Icons.notes_rounded,
                      child: Column(
                        children: [
                          _FormField(
                            controller: _description,
                            label: 'Description',
                            hint: 'What was this for?',
                            optional: true,
                          ),
                          const SizedBox(height: 13),
                          _FormField(
                            controller: _merchant,
                            label: 'Merchant / vendor',
                            hint: 'Shop, hotel or operator',
                            optional: true,
                          ),
                          const SizedBox(height: 13),
                          _FormField(
                            controller: _bill,
                            label: 'Bill / reference number',
                            hint: 'Invoice, PNR or bill no.',
                            optional: true,
                          ),
                          const SizedBox(height: 13),
                          _FormField(
                            controller: _notes,
                            label: 'Notes',
                            hint: 'Anything worth remembering',
                            optional: true,
                            maxLines: 3,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _Section(
                      title: 'Receipts',
                      icon: Icons.receipt_long_rounded,
                      trailing: Text(
                        '$_receiptCount / 5',
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              color: _receiptCount >= 5 ? t.amber : t.faint,
                            ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (_existingReceipts.isEmpty && _newPhotos.isEmpty)
                            Text(
                              'No receipt attached. Adding one is optional — the PDF will state that no receipt is available.',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: t.muted,
                                  ),
                            )
                          else
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final receipt in _existingReceipts)
                                  if (!_removedPaths.contains(receipt.relativePath))
                                    Stack(
                                      clipBehavior: Clip.none,
                                      children: [
                                        Pressable(
                                          onTap: () => openReceiptViewer(
                                            context,
                                            receipt.relativePath,
                                          ),
                                          borderRadius: 12,
                                          child: StoredReceiptImage(
                                            relativePath: receipt.relativePath,
                                            width: 76,
                                            height: 76,
                                          ),
                                        ),
                                        Positioned(
                                          top: -6,
                                          right: -6,
                                          child: _RemoveBadge(
                                            onTap: () => setState(
                                              () => _removedPaths.add(
                                                receipt.relativePath,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                for (final photo in _newPhotos)
                                  Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(12),
                                        child: Image.file(
                                          File(photo.path),
                                          width: 76,
                                          height: 76,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, _, _) => Container(
                                            width: 76,
                                            height: 76,
                                            color: t.canvasAlt,
                                            child: const Icon(
                                              Icons.broken_image_outlined,
                                            ),
                                          ),
                                        ),
                                      ),
                                      Positioned(
                                        top: -6,
                                        right: -6,
                                        child: _RemoveBadge(
                                          onTap: () =>
                                              setState(() => _newPhotos.remove(photo)),
                                        ),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: _ReceiptAction(
                                  icon: Icons.photo_camera_outlined,
                                  label: 'Camera',
                                  onTap: () => _addPhotos(ImageSource.camera),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _ReceiptAction(
                                  icon: Icons.photo_library_outlined,
                                  label: 'Gallery',
                                  onTap: () => _addPhotos(ImageSource.gallery),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _ReceiptAction(
                                  icon: Icons.add_rounded,
                                  label: 'Add',
                                  onTap: _showAddReceiptSheet,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (_editing) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: t.canvasAlt.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: t.border),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.info_outline_rounded, size: 18, color: t.faint),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Refunds are added from the expense detail screen.',
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: t.muted,
                                    ),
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
                  label: _editing ? 'Save changes' : 'Add expense',
                  icon: Icons.check_rounded,
                  loading: _saving,
                  onPressed: _save,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.icon,
    required this.child,
    this.trailing,
  });

  final String title;
  final IconData icon;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return SoftCard(
      padding: const EdgeInsets.fromLTRB(18, 15, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 17, color: t.muted),
              const SizedBox(width: 7),
              Text(title, style: Theme.of(context).textTheme.titleSmall),
              const Spacer(),
              ?trailing,
            ],
          ),
          const SizedBox(height: 15),
          child,
        ],
      ),
    );
  }
}

class _CategoryChoice extends StatelessWidget {
  const _CategoryChoice({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final ExpenseCategory category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = categoryColor(context, category);
    final t = AppTokens.of(context);
    return Pressable(
      onTap: onTap,
      borderRadius: 12,
      child: AnimatedContainer(
        duration: AppMotion.fast,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.12) : t.surfaceRaised,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? color : t.border,
            width: selected ? 1.3 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(categoryIcon(category), size: 15, color: selected ? color : t.muted),
            const SizedBox(width: 5),
            Text(
              category.label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: selected ? color : t.muted,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    fontSize: 10,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SimpleChoice extends StatelessWidget {
  const _SimpleChoice({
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
    return Pressable(
      onTap: onTap,
      borderRadius: 11,
      child: AnimatedContainer(
        duration: AppMotion.fast,
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? t.primary : t.surfaceRaised,
          borderRadius: BorderRadius.circular(11),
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
    );
  }
}

class _FormField extends StatelessWidget {
  const _FormField({
    required this.controller,
    required this.label,
    required this.hint,
    this.optional = false,
    this.maxLines = 1,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final bool optional;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(label, optional: optional),
        TextField(
          controller: controller,
          maxLines: maxLines,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(hintText: hint),
        ),
      ],
    );
  }
}

class _SmallField extends StatelessWidget {
  const _SmallField({
    required this.controller,
    required this.hint,
    required this.icon,
  });

  final TextEditingController controller;
  final String hint;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      textCapitalization: TextCapitalization.words,
      style: Theme.of(context).textTheme.bodySmall,
      decoration: InputDecoration(
        hintText: hint,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        prefixIcon: Icon(icon, size: 15),
        prefixIconConstraints: const BoxConstraints(minWidth: 32),
      ),
    );
  }
}

class _TapField extends StatelessWidget {
  const _TapField({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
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
        child: Row(
          children: [
            Icon(icon, size: 17, color: t.faint),
            const SizedBox(width: 8),
            Expanded(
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
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: t.ink,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ],
              ),
            ),
            Icon(Icons.expand_more_rounded, size: 17, color: t.faint),
          ],
        ),
      ),
    );
  }
}

class _RemoveBadge extends StatelessWidget {
  const _RemoveBadge({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 21,
        height: 21,
        decoration: BoxDecoration(
          color: t.ink,
          shape: BoxShape.circle,
          border: Border.all(color: t.surface, width: 1.5),
        ),
        child: Icon(Icons.close_rounded, size: 12, color: t.surface),
      ),
    );
  }
}

class _ReceiptAction extends StatelessWidget {
  const _ReceiptAction({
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
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: t.surfaceRaised,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: t.border),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: t.muted),
            const SizedBox(width: 5),
            Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: t.muted,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
