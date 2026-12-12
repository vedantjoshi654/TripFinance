import 'dart:convert';
import 'dart:io';

import 'package:cross_file/cross_file.dart';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;

import '../core/dates.dart';
import '../core/ledger.dart';
import '../core/money.dart';
import '../data/app_repository.dart';
import '../models.dart';
import '../services/backup_service.dart';
import '../services/receipt_service.dart';
import '../services/report_service.dart';

class AppException implements Exception {
  const AppException(this.message);
  final String message;
  @override
  String toString() => message;
}

class AppController extends ChangeNotifier {
  AppController({
    required this.repository,
    required this.receipts,
    required this.backupService,
    required this.reportService,
  });

  final AppRepository repository;
  final ReceiptService receipts;
  final BackupService backupService;
  final ReportService reportService;

  AppData data = AppData.empty();
  bool isReady = false;
  bool isGeneratingReport = false;
  bool isRestoring = false;
  String? startupError;
  String? lastSaveError;
  String appVersion = '1.0.0';
  Map<String, int> storageStats = const {};
  Future<void> _saveQueue = Future<void>.value();

  static Future<AppController> boot() async {
    final repository = await AppRepository.open();
    final controller = AppController(
      repository: repository,
      receipts: ReceiptService(repository),
      backupService: BackupService(repository),
      reportService: ReportService(),
    );
    await controller.initialize();
    return controller;
  }

  Future<void> initialize() async {
    try {
      data = await repository.load();
      try {
        final info = await PackageInfo.fromPlatform();
        appVersion = info.version;
      } catch (_) {}
      await refreshStats();
      isReady = true;
    } catch (error) {
      startupError = 'Could not open local data: $error';
      data = AppData.empty();
      isReady = true;
    }
    notifyListeners();
  }

  Profile get profile => data.profile;
  AppSettings get settings => data.settings;

  Tour? get activeTour => data.activeTour;

  List<Tour> get activeTours {
    final list = data.tours.where((tour) => tour.isActive).toList();
    list.sort((a, b) => b.startDate.compareTo(a.startDate));
    return list;
  }

  List<Tour> get completedTours {
    final list = data.tours.where((tour) => !tour.isActive).toList();
    list.sort((a, b) => b.endDate.compareTo(a.endDate));
    return list;
  }

  List<Tour> get allTours {
    final list = [...data.tours];
    list.sort((a, b) {
      final status = a.isActive == b.isActive ? 0 : (a.isActive ? -1 : 1);
      if (status != 0) return status;
      return b.startDate.compareTo(a.startDate);
    });
    return list;
  }

  Tour? tourById(String? id) {
    if (id == null) return null;
    for (final tour in data.tours) {
      if (tour.id == id) return tour;
    }
    return null;
  }

  Expense? expenseById(String tourId, String expenseId) {
    final tour = tourById(tourId);
    if (tour == null) return null;
    for (final expense in tour.expenses) {
      if (expense.id == expenseId) return expense;
    }
    return null;
  }

  LedgerSummary summaryFor(Tour tour, {String? from, String? to}) =>
      LedgerEngine.summarize(tour, from: from, to: to);

  LedgerSummary activeSummary() {
    final tour = activeTour;
    return tour == null
        ? const LedgerSummary(
            openingPaise: 0,
            advancesInPeriodPaise: 0,
            givenPaise: 0,
            grossPaise: 0,
            refundsPaise: 0,
            spentPaise: 0,
            remainingPaise: 0,
            expenseCount: 0,
            receiptCount: 0,
            expensesWithReceipts: 0,
          )
        : LedgerEngine.tourSummary(tour);
  }

  String defaultExpenseDate(Tour tour) {
    final today = todayIso();
    if (today.compareTo(tour.startDate) < 0) return tour.startDate;
    if (today.compareTo(tour.endDate) > 0) return tour.endDate;
    return today;
  }

  Expense? lastExpense(Tour tour) {
    if (tour.expenses.isEmpty) return null;
    final list = [...tour.expenses];
    list.sort((a, b) {
      final created = b.createdAt.compareTo(a.createdAt);
      if (created != 0) return created;
      return b.date.compareTo(a.date);
    });
    return list.first;
  }

  Future<void> _commit(void Function() change) {
    change();
    notifyListeners();
    final snapshot = AppData.fromJson(data.toJson());
    _saveQueue = _saveQueue.then((_) => repository.save(snapshot)).catchError((
      Object error,
    ) {
      lastSaveError = 'Could not save changes. ${_friendlyError(error)}';
      notifyListeners();
    });
    return _saveQueue;
  }

  void clearError() {
    lastSaveError = null;
    startupError = null;
    notifyListeners();
  }

  Future<void> refreshStats() async {
    try {
      storageStats = await repository.storageStats();
    } catch (_) {
      storageStats = const {};
    }
  }

  Future<Tour> createTour({
    required String title,
    required String destination,
    required String purpose,
    required String startDate,
    required String endDate,
    String projectRef = '',
    String notes = '',
    int? dailyBudgetPaise,
    int? initialAdvancePaise,
    String? initialAdvanceDate,
    PaymentMethod initialAdvanceMethod = PaymentMethod.cash,
    String initialAdvanceReference = '',
    String initialAdvanceNote = '',
  }) async {
    if (title.trim().isEmpty) {
      throw const AppException('Add a tour title.');
    }
    if (endDate.compareTo(startDate) < 0) {
      throw const AppException('The end date cannot be before the start date.');
    }
    if (initialAdvancePaise != null && initialAdvancePaise <= 0) {
      throw const AppException('Initial advance must be greater than ₹0.00.');
    }
    late Tour tour;
    await _commit(() {
      final advances = <Advance>[];
      if (initialAdvancePaise != null && initialAdvancePaise > 0) {
        advances.add(
          Advance(
            amountPaise: initialAdvancePaise,
            date: initialAdvanceDate ?? startDate,
            method: initialAdvanceMethod,
            reference: initialAdvanceReference.trim(),
            note: initialAdvanceNote.trim().isEmpty
                ? 'Initial advance'
                : initialAdvanceNote.trim(),
          ),
        );
      }
      tour = Tour(
        title: title.trim(),
        destination: destination.trim(),
        purpose: purpose.trim(),
        startDate: startDate,
        endDate: endDate,
        projectRef: projectRef.trim(),
        notes: notes.trim(),
        dailyBudgetPaise: dailyBudgetPaise,
        advances: advances,
      );
      data.tours.insert(0, tour);
      data.settings.activeTourId = tour.id;
    });
    return tour;
  }

  Future<void> saveTour(Tour updated) async {
    final index = data.tours.indexWhere((tour) => tour.id == updated.id);
    if (index < 0) throw const AppException('That tour no longer exists.');
    if (updated.endDate.compareTo(updated.startDate) < 0) {
      throw const AppException('The end date cannot be before the start date.');
    }
    await _commit(() {
      updated.updatedAt = DateTime.now();
      data.tours[index] = updated;
    });
  }

  Future<void> setActiveTour(String tourId) async {
    if (tourById(tourId) == null) return;
    if (data.settings.activeTourId == tourId) return;
    await _commit(() {
      data.settings.activeTourId = tourId;
    });
  }

  Future<void> setTourStatus(String tourId, TourStatus status) async {
    final tour = tourById(tourId);
    if (tour == null) return;
    await _commit(() {
      tour.status = status;
      tour.completedAt = status == TourStatus.completed ? DateTime.now() : null;
      tour.updatedAt = DateTime.now();
    });
  }

  Future<void> deleteTour(String tourId) async {
    final tour = tourById(tourId);
    if (tour == null) return;
    final reports = data.reports
        .where((report) => report.tourId == tourId)
        .toList();
    await _commit(() {
      data.tours.removeWhere((item) => item.id == tourId);
      data.reports.removeWhere((report) => report.tourId == tourId);
      if (data.settings.activeTourId == tourId) {
        final active = data.tours.where((item) => item.isActive).toList();
        data.settings.activeTourId = active.isNotEmpty
            ? active.first.id
            : (data.tours.isNotEmpty ? data.tours.first.id : null);
      }
    });
    await receipts.deleteTourReceipts(tourId);
    for (final report in reports) {
      final file = await repository.resolveRelative(report.relativePath);
      try {
        await file?.delete();
      } catch (_) {}
    }
    await refreshStats();
    notifyListeners();
  }

  Future<void> addAdvance({
    required String tourId,
    required int amountPaise,
    required String date,
    required PaymentMethod method,
    String reference = '',
    String note = '',
  }) async {
    final tour = tourById(tourId);
    if (tour == null) throw const AppException('That tour no longer exists.');
    if (amountPaise <= 0) {
      throw const AppException('Advance must be greater than ₹0.00.');
    }
    await _commit(() {
      tour.advances.add(
        Advance(
          amountPaise: amountPaise,
          date: date,
          method: method,
          reference: reference.trim(),
          note: note.trim(),
        ),
      );
      tour.updatedAt = DateTime.now();
    });
  }

  Future<void> updateAdvance({
    required String tourId,
    required String advanceId,
    required int amountPaise,
    required String date,
    required PaymentMethod method,
    String reference = '',
    String note = '',
  }) async {
    final tour = tourById(tourId);
    if (tour == null) throw const AppException('That tour no longer exists.');
    final advance = _firstOrNull(
      tour.advances.where((item) => item.id == advanceId),
    );
    if (advance == null) throw const AppException('That advance no longer exists.');
    if (amountPaise <= 0) {
      throw const AppException('Advance must be greater than ₹0.00.');
    }
    await _commit(() {
      advance
        ..amountPaise = amountPaise
        ..date = date
        ..method = method
        ..reference = reference.trim()
        ..note = note.trim();
      tour.updatedAt = DateTime.now();
    });
  }

  Future<void> deleteAdvance(String tourId, String advanceId) async {
    final tour = tourById(tourId);
    if (tour == null) return;
    await _commit(() {
      tour.advances.removeWhere((advance) => advance.id == advanceId);
      tour.updatedAt = DateTime.now();
    });
  }

  void validateExpenseDates(
    Tour tour,
    Expense expense, {
    bool extendTourDates = false,
  }) {
    if (expense.amountPaise <= 0) {
      throw const AppException('Expense must be greater than ₹0.00.');
    }
    if (!extendTourDates && !isWithin(expense.date, tour.startDate, tour.endDate)) {
      throw const AppException('Expense date is outside the tour dates.');
    }
  }

  Future<Expense> addExpense({
    required String tourId,
    required Expense expense,
    List<XFile> attachments = const [],
    bool extendTourDates = false,
  }) async {
    final tour = tourById(tourId);
    if (tour == null) throw const AppException('That tour no longer exists.');
    final existing = expenseById(tourId, expense.id);
    if (existing != null) return existing;
    validateExpenseDates(tour, expense, extendTourDates: extendTourDates);
    if (expense.receipts.length + attachments.length > 5) {
      throw const AppException('Attach no more than 5 receipts to one expense.');
    }
    final imported = <Receipt>[];
    try {
      for (final attachment in attachments) {
        imported.add(
          await receipts.importReceipt(
            source: attachment,
            tourId: tour.id,
            receiptId: newId(),
          ),
        );
      }
    } catch (error) {
      for (final receipt in imported) {
        await receipts.delete(receipt.relativePath);
      }
      throw AppException(_friendlyError(error));
    }
    expense.receipts = [...expense.receipts, ...imported];
    await _commit(() {
      if (extendTourDates) {
        if (expense.date.compareTo(tour.startDate) < 0) {
          tour.startDate = expense.date;
        }
        if (expense.date.compareTo(tour.endDate) > 0) {
          tour.endDate = expense.date;
        }
      }
      tour.expenses.insert(0, expense);
      tour.updatedAt = DateTime.now();
    });
    await refreshStats();
    return expense;
  }

  Future<Expense> updateExpense({
    required String tourId,
    required String expenseId,
    required Expense updated,
    List<XFile> newReceipts = const [],
    Set<String> removedReceiptPaths = const {},
    bool extendTourDates = false,
  }) async {
    final tour = tourById(tourId);
    if (tour == null) throw const AppException('That tour no longer exists.');
    final index = tour.expenses.indexWhere((expense) => expense.id == expenseId);
    if (index < 0) throw const AppException('That expense no longer exists.');
    final old = tour.expenses[index];
    validateExpenseDates(tour, updated, extendTourDates: extendTourDates);
    try {
      LedgerEngine.validateExpenseEdit(old, updated.amountPaise);
    } on LedgerException catch (error) {
      throw AppException(error.message);
    }
    final kept = old.receipts
        .where((receipt) => !removedReceiptPaths.contains(receipt.relativePath))
        .toList();
    if (kept.length + newReceipts.length > 5) {
      throw const AppException('Attach no more than 5 receipts to one expense.');
    }
    final imported = <Receipt>[];
    try {
      for (final attachment in newReceipts) {
        imported.add(
          await receipts.importReceipt(
            source: attachment,
            tourId: tour.id,
            receiptId: newId(),
          ),
        );
      }
    } catch (error) {
      for (final receipt in imported) {
        await receipts.delete(receipt.relativePath);
      }
      throw AppException(_friendlyError(error));
    }
    updated.receipts = [...kept, ...imported];
    updated.refunds = old.refunds;
    updated.createdAt = old.createdAt;
    updated.updatedAt = DateTime.now();
    await _commit(() {
      if (extendTourDates) {
        if (updated.date.compareTo(tour.startDate) < 0) {
          tour.startDate = updated.date;
        }
        if (updated.date.compareTo(tour.endDate) > 0) {
          tour.endDate = updated.date;
        }
      }
      tour.expenses[index] = updated;
      tour.updatedAt = DateTime.now();
    });
    for (final path in removedReceiptPaths) {
      await receipts.delete(path);
    }
    await refreshStats();
    return updated;
  }

  Future<void> deleteExpense(String tourId, String expenseId) async {
    final tour = tourById(tourId);
    if (tour == null) return;
    final existing = expenseById(tourId, expenseId);
    if (existing == null) return;
    try {
      LedgerEngine.validateExpenseDelete(existing);
    } on LedgerException catch (error) {
      throw AppException(error.message);
    }
    Expense? removed;
    await _commit(() {
      final index = tour.expenses.indexWhere((expense) => expense.id == expenseId);
      if (index >= 0) removed = tour.expenses.removeAt(index);
      tour.updatedAt = DateTime.now();
    });
    if (removed != null) {
      for (final receipt in removed!.receipts) {
        await receipts.delete(receipt.relativePath);
      }
    }
    await refreshStats();
  }

  Future<Expense> duplicateExpense(
    String tourId,
    String expenseId, {
    String? date,
  }) async {
    final tour = tourById(tourId);
    if (tour == null) throw const AppException('That tour no longer exists.');
    final source = expenseById(tourId, expenseId);
    if (source == null) throw const AppException('That expense no longer exists.');
    final copy = Expense(
      date: date ?? defaultExpenseDate(tour),
      time: nowTimeIso(),
      category: source.category,
      amountPaise: source.amountPaise,
      description: source.description,
      merchant: source.merchant,
      paymentMethod: source.paymentMethod,
      billRef: '',
      notes: source.notes,
      fromLocation: source.fromLocation,
      toLocation: source.toLocation,
      transportMode: source.transportMode,
      vehicleRef: source.vehicleRef,
    );
    return addExpense(tourId: tour.id, expense: copy);
  }

  Future<List<Expense>> repeatExpensesToDate({
    required String tourId,
    required List<Expense> items,
    required String targetDate,
  }) async {
    final tour = tourById(tourId);
    if (tour == null) throw const AppException('That tour no longer exists.');
    final created = <Expense>[];
    for (final source in items) {
      final copy = Expense(
        date: targetDate,
        time: nowTimeIso(),
        category: source.category,
        amountPaise: source.amountPaise,
        description: source.description,
        merchant: source.merchant,
        paymentMethod: source.paymentMethod,
        billRef: '',
        notes: source.notes,
        fromLocation: source.fromLocation,
        toLocation: source.toLocation,
        transportMode: source.transportMode,
        vehicleRef: source.vehicleRef,
      );
      created.add(await addExpense(tourId: tour.id, expense: copy));
    }
    return created;
  }

  Future<Expense> repeatLastExpense(Tour tour, {String? date}) async {
    final last = lastExpense(tour);
    if (last == null) throw const AppException('No earlier expense to repeat.');
    return duplicateExpense(tour.id, last.id, date: date);
  }

  Future<void> addRefund({
    required String tourId,
    required String expenseId,
    required int amountPaise,
    required String date,
    String reason = '',
  }) async {
    final tour = tourById(tourId);
    if (tour == null) throw const AppException('That tour no longer exists.');
    final expense = expenseById(tourId, expenseId);
    if (expense == null) throw const AppException('That expense no longer exists.');
    if (date.compareTo(expense.date) < 0) {
      throw const AppException('A refund cannot be dated before the expense.');
    }
    try {
      LedgerEngine.validateRefund(expense, amountPaise);
    } on LedgerException catch (error) {
      throw AppException(error.message);
    }
    await _commit(() {
      expense.refunds.add(
        Refund(amountPaise: amountPaise, date: date, reason: reason.trim()),
      );
      tour.updatedAt = DateTime.now();
    });
  }

  Future<void> deleteRefund(
    String tourId,
    String expenseId,
    String refundId,
  ) async {
    final tour = tourById(tourId);
    if (tour == null) return;
    final expense = expenseById(tourId, expenseId);
    if (expense == null) return;
    await _commit(() {
      expense.refunds.removeWhere((refund) => refund.id == refundId);
      tour.updatedAt = DateTime.now();
    });
  }

  Future<void> saveProfile({
    required String employeeName,
    required String employeeCode,
    required String designation,
    required String department,
    required String companyName,
    required String companyAddress,
    XFile? logo,
    bool removeLogo = false,
  }) async {
    String? logoPath = data.profile.logoPath;
    if (logo != null) {
      try {
        logoPath = await receipts.importLogo(logo);
      } catch (error) {
        throw AppException(_friendlyError(error));
      }
    } else if (removeLogo) {
      if (logoPath != null) {
        await receipts.delete(logoPath);
      }
      logoPath = null;
    }
    await _commit(() {
      data.profile
        ..employeeName = employeeName.trim()
        ..employeeCode = employeeCode.trim()
        ..designation = designation.trim()
        ..department = department.trim()
        ..companyName = companyName.trim()
        ..companyAddress = companyAddress.trim()
        ..logoPath = logoPath;
    });
  }

  Future<void> completeOnboarding({Profile? profile}) async {
    await _commit(() {
      if (profile != null) {
        data.profile
          ..employeeName = profile.employeeName.trim()
          ..employeeCode = profile.employeeCode.trim()
          ..designation = profile.designation.trim()
          ..department = profile.department.trim()
          ..companyName = profile.companyName.trim()
          ..companyAddress = profile.companyAddress.trim();
      }
      data.settings.onboardingComplete = true;
    });
  }

  Future<void> updateSettings(void Function(AppSettings settings) change) async {
    await _commit(() => change(data.settings));
  }

  Future<void> setLastBackupNow() async {
    await _commit(() => data.settings.lastBackupAt = DateTime.now());
  }

  Future<Tour> loadSampleTour() async {
    final existing = _firstOrNull(
      data.tours.where((tour) => tour.projectRef == 'SAMPLE'),
    );
    if (existing != null) {
      await setActiveTour(existing.id);
      return existing;
    }
    final today = DateTime.now();
    final start = isoDate(addDays(today, -2));
    final end = isoDate(today);
    final dayOne = isoDate(addDays(today, -2));
    final dayTwo = isoDate(addDays(today, -1));
    final dayThree = isoDate(today);

    final dinner = Expense(
      date: dayThree,
      time: '20:15',
      category: ExpenseCategory.dinner,
      amountPaise: 220000,
      description: 'Team dinner',
      merchant: 'The Terrace',
      paymentMethod: PaymentMethod.card,
      refunds: [
        Refund(
          amountPaise: 10000,
          date: dayThree,
          reason: 'Billing correction',
        ),
      ],
    );

    final tour = Tour(
      title: 'Pune client visit',
      destination: 'Pune',
      purpose: 'Quarterly client review and site inspection',
      startDate: start,
      endDate: end,
      projectRef: 'SAMPLE',
      notes:
          'Sample tour with the acceptance fixture: ₹5,000 + ₹1,000 advances, ₹6,400 gross expenses and a ₹100 refund.',
      advances: [
        Advance(
          amountPaise: 500000,
          date: dayOne,
          method: PaymentMethod.bankTransfer,
          reference: 'NEFT-884021',
          note: 'Initial advance',
        ),
        Advance(
          amountPaise: 100000,
          date: dayTwo,
          method: PaymentMethod.upi,
          reference: 'UPI-2091',
          note: 'Top-up advance',
        ),
      ],
      expenses: [
        Expense(
          date: dayOne,
          time: '14:30',
          category: ExpenseCategory.hotel,
          amountPaise: 100000,
          description: 'Hotel — night 1',
          merchant: 'Blue Orchid',
          paymentMethod: PaymentMethod.card,
          billRef: 'HO-4412',
        ),
        Expense(
          date: dayTwo,
          time: '09:10',
          category: ExpenseCategory.busTrainFlight,
          amountPaise: 320000,
          description: 'Train — Pune to Mumbai',
          merchant: 'IRCTC',
          paymentMethod: PaymentMethod.upi,
          billRef: 'PNR-7841203',
        ),
        dinner,
      ],
    );
    await _commit(() {
      data.tours.insert(0, tour);
      data.settings.activeTourId = tour.id;
      data.settings.onboardingComplete = true;
    });
    return tour;
  }

  Future<void> clearAllData() async {
    await _saveQueue;
    final theme = data.settings.themeMode;
    data = AppData(
      settings: AppSettings(onboardingComplete: true, themeMode: theme),
    );
    await repository.save(data);
    await repository.clearExpenseDraft();
    notifyListeners();
    for (final directory in [
      repository.receiptsDir,
      repository.reportsDir,
      repository.backupsDir,
      repository.profileDir,
    ]) {
      try {
        if (await directory.exists()) await directory.delete(recursive: true);
      } catch (_) {}
    }
    await repository.ensureDirectories();
    await refreshStats();
    notifyListeners();
  }

  Future<Map<String, dynamic>?> loadExpenseDraft() =>
      repository.loadExpenseDraft();

  Future<void> saveExpenseDraft(Map<String, dynamic> draft) =>
      repository.saveExpenseDraft(draft);

  Future<void> clearExpenseDraft() => repository.clearExpenseDraft();

  Future<ReportRecord> generateReport({
    required String tourId,
    required String scope,
    required String periodStart,
    required String periodEnd,
    required bool includeReceipts,
    String style = 'simple',
  }) async {
    final tour = tourById(tourId);
    if (tour == null) throw const AppException('That tour no longer exists.');
    if (scope != 'full' && scope != 'day' && scope != 'range') {
      throw const AppException('Choose a report scope.');
    }
    final normalizedStyle = style == 'detailed' ? 'detailed' : 'simple';
    final effectiveIncludeReceipts =
        normalizedStyle == 'detailed' && includeReceipts;
    final span = LedgerEngine.financialSpan(tour);
    final effectiveStart = scope == 'full' ? span.start : periodStart;
    final effectiveEnd = scope == 'full' ? span.end : periodEnd;
    if (scope != 'full' && effectiveEnd.compareTo(effectiveStart) < 0) {
      throw const AppException('The report end date cannot be before start date.');
    }
    isGeneratingReport = true;
    notifyListeners();
    try {
      final snapshotTour = Tour.fromJson(tour.toJson());
      final snapshotProfile = Profile.fromJson(profile.toJson());
      final number = _nextReportNumber(tour);
      final periodExpenses = snapshotTour.expenses
          .where(
            (expense) =>
                scope == 'full' ||
                (expense.date.compareTo(effectiveStart) >= 0 &&
                    expense.date.compareTo(effectiveEnd) <= 0),
          )
          .toList();
      final images = <ReportReceiptImage>[];
      if (effectiveIncludeReceipts) {
        var totalBytes = 0;
        for (final expense in periodExpenses) {
          for (final receipt in expense.receipts) {
            if (totalBytes > 60 * 1024 * 1024) break;
            final file = await receipts.resolve(receipt.relativePath);
            if (file == null) continue;
            try {
              final bytes = await file.readAsBytes();
              totalBytes += bytes.length;
              images.add(
                ReportReceiptImage(expenseId: expense.id, bytes: bytes),
              );
            } catch (_) {}
          }
        }
      }
      Uint8List? logo;
      if (normalizedStyle == 'detailed' && snapshotProfile.logoPath != null) {
        final file = await receipts.resolve(snapshotProfile.logoPath!);
        if (file != null) {
          try {
            logo = await file.readAsBytes();
          } catch (_) {}
        }
      }
      final summary = scope == 'full'
          ? LedgerEngine.tourSummary(snapshotTour)
          : LedgerEngine.summarize(
              snapshotTour,
              from: effectiveStart,
              to: effectiveEnd,
            );
      final result = await reportService.generate(
        ReportBuildRequest(
          tour: snapshotTour,
          profile: snapshotProfile,
          reportNumber: number,
          scope: scope,
          style: normalizedStyle,
          periodStart: effectiveStart,
          periodEnd: effectiveEnd,
          includeReceipts: effectiveIncludeReceipts,
          receiptImages: images,
          logoBytes: logo,
          appVersion: appVersion,
        ),
      );
      final file = await repository.writeReport(number, result.bytes);
      final relative = p
          .relative(file.path, from: repository.root.path)
          .replaceAll('\\', '/');
      final record = ReportRecord(
        tourId: tourId,
        reportNumber: number,
        scope: scope,
        style: normalizedStyle,
        periodStart: effectiveStart,
        periodEnd: effectiveEnd,
        generatedAt: DateTime.now(),
        includeReceipts: effectiveIncludeReceipts,
        relativePath: relative,
        pageCount: result.pageCount,
        givenPaise: summary.givenPaise,
        grossPaise: summary.grossPaise,
        refundsPaise: summary.refundsPaise,
        spentPaise: summary.spentPaise,
        remainingPaise: summary.remainingPaise,
        missingReceiptCount: summary.missingReceiptCount,
      );
      await _commit(() {
        data.reports.insert(0, record);
      });
      await refreshStats();
      return record;
    } on ReportException catch (error) {
      throw AppException(error.message);
    } finally {
      isGeneratingReport = false;
      notifyListeners();
    }
  }

  String _nextReportNumber(Tour tour) {
    final now = DateTime.now();
    final y = now.year.toString().padLeft(4, '0');
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    final code = _shortCode(tour.id);
    var sequence = data.reports.where((report) => report.tourId == tour.id).length + 1;
    while (true) {
      final candidate =
          'TET-$y$m$d-$code-${sequence.toString().padLeft(3, '0')}';
      if (!data.reports.any((report) => report.reportNumber == candidate)) {
        return candidate;
      }
      sequence++;
    }
  }

  String _shortCode(String id) {
    var hash = 0x811c9dc5;
    for (final unit in id.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    final raw = hash.toRadixString(36).toUpperCase().padLeft(4, '0');
    return raw.substring(raw.length - 4);
  }

  Future<File?> reportFile(ReportRecord record) =>
      repository.resolveRelative(record.relativePath);

  Future<void> deleteReport(ReportRecord record) async {
    final file = await reportFile(record);
    await _commit(() {
      data.reports.removeWhere((item) => item.id == record.id);
    });
    try {
      await file?.delete();
    } catch (_) {}
    await refreshStats();
  }

  List<ReportRecord> reportsForTour(String tourId) {
    final list = data.reports.where((report) => report.tourId == tourId).toList();
    list.sort((a, b) => b.generatedAt.compareTo(a.generatedAt));
    return list;
  }

  List<ReportRecord> get allReports {
    final list = [...data.reports];
    list.sort((a, b) => b.generatedAt.compareTo(a.generatedAt));
    return list;
  }

  Future<File> exportCsv(
    String tourId, {
    required String periodStart,
    required String periodEnd,
    bool detailed = false,
  }) async {
    final tour = tourById(tourId);
    if (tour == null) throw const AppException('That tour no longer exists.');
    if (!detailed) {
      return _exportSimpleCsv(
        tour,
        periodStart: periodStart,
        periodEnd: periodEnd,
      );
    }
    final rows = <List<String>>[
      [
        'Date',
        'Type',
        'Category',
        'Description',
        'Merchant',
        'Payment Method',
        'Gross Amount',
        'Refunds',
        'Net Amount',
        'Bill / Reference',
        'Receipts',
        'Notes',
      ],
    ];
    final events = <({String date, int order, List<String> row})>[];
    for (final advance in tour.advances) {
      if (advance.date.compareTo(periodStart) < 0 ||
          advance.date.compareTo(periodEnd) > 0) {
        continue;
      }
      events.add((
        date: advance.date,
        order: 0,
        row: [
          advance.date,
          'Advance',
          '',
          'Advance received',
          '',
          advance.method.label,
          _csvMoney(advance.amountPaise),
          '0.00',
          _csvMoney(advance.amountPaise),
          [advance.reference, advance.note].where((value) => value.isNotEmpty).join(' · '),
          '',
          '',
        ],
      ));
    }
    for (final expense in tour.expenses) {
      if (expense.date.compareTo(periodStart) < 0 ||
          expense.date.compareTo(periodEnd) > 0) {
        continue;
      }
      final refunds = expense.refunds
          .where(
            (refund) =>
                refund.date.compareTo(periodStart) >= 0 &&
                refund.date.compareTo(periodEnd) <= 0,
          )
          .fold<int>(0, (sum, refund) => sum + refund.amountPaise);
      events.add((
        date: expense.date,
        order: 1,
        row: [
          expense.date,
          'Expense',
          expense.category.label,
          expense.description.isEmpty ? expense.category.label : expense.description,
          expense.merchant,
          expense.paymentMethod.label,
          _csvMoney(expense.amountPaise),
          _csvMoney(refunds),
          _csvMoney(expense.amountPaise - refunds),
          expense.billRef,
          expense.receipts.length.toString(),
          expense.notes,
        ],
      ));
    }
    events.sort((a, b) {
      final date = a.date.compareTo(b.date);
      if (date != 0) return date;
      return a.order.compareTo(b.order);
    });
    for (final event in events) {
      rows.add(event.row);
    }
    final buffer = StringBuffer('\uFEFF');
    for (final row in rows) {
      buffer.writeln(row.map(_csvCell).join(','));
    }
    final safeName = tour.destination
        .replaceAll(RegExp(r'[^A-Za-z0-9]+'), '-')
        .replaceAll(RegExp('-+'), '-')
        .replaceAll(RegExp(r'^-|-$'), '');
    final stamp = DateTime.now().millisecondsSinceEpoch;
    return repository.writeTempFile(
      'tour-expense-${safeName.isEmpty ? 'tour' : safeName}-$stamp.csv',
      utf8.encode(buffer.toString()),
    );
  }

  Future<File> _exportSimpleCsv(
    Tour tour, {
    required String periodStart,
    required String periodEnd,
  }) async {
    final days = LedgerEngine.dayExpenseBreakdown(
      tour,
      from: periodStart,
      to: periodEnd,
    );
    final summary = LedgerEngine.summarize(
      tour,
      from: periodStart,
      to: periodEnd,
    );
    final rows = <List<String>>[
      ['Date', 'Item / Category', 'Count', 'Amount (INR)'],
    ];
    var totalCount = 0;
    for (final day in days) {
      final dateLabel = formatDateDayFull(day.date);
      for (final item in day.items) {
        rows.add([
          dateLabel,
          item.category.label,
          '${item.count}',
          _csvMoney(item.grossPaise),
        ]);
      }
      for (final refund in day.refunds) {
        rows.add([
          dateLabel,
          'Refund (${refund.category.label})',
          '${refund.count}',
          _csvMoney(-refund.amountPaise),
        ]);
      }
      totalCount += day.itemCount;
      rows.add([
        dateLabel,
        'Day Total ($dateLabel)',
        '${day.itemCount}',
        _csvMoney(day.netPaise),
      ]);
    }
    rows.add([
      '',
      'Grand Total (Spent)',
      '$totalCount',
      _csvMoney(summary.spentPaise),
    ]);
    if (summary.givenPaise > 0) {
      rows.add(['', 'Advance Given', '', _csvMoney(summary.givenPaise)]);
      rows.add([
        '',
        summary.remainingPaise < 0 ? 'Extra Spent (To Claim)' : 'Remaining',
        '',
        _csvMoney(summary.remainingPaise),
      ]);
    }
    final buffer = StringBuffer('\uFEFF');
    for (final row in rows) {
      buffer.writeln(row.map(_csvCell).join(','));
    }
    final safeName = tour.destination
        .replaceAll(RegExp(r'[^A-Za-z0-9]+'), '-')
        .replaceAll(RegExp('-+'), '-')
        .replaceAll(RegExp(r'^-|-$'), '');
    final stamp = DateTime.now().millisecondsSinceEpoch;
    return repository.writeTempFile(
      'tour-daywise-summary-${safeName.isEmpty ? 'tour' : safeName}-$stamp.csv',
      utf8.encode(buffer.toString()),
    );
  }

  String _csvMoney(int paise) =>
      formatPaise(paise, symbol: false).replaceAll(',', '');

  String _csvCell(String value) {
    final safe = value.replaceAll('"', '""');
    return '"$safe"';
  }

  Future<BackupExport> exportBackup({String? preferredName}) async {
    final export = await backupService.export(
      AppData.fromJson(data.toJson()),
      appVersion: appVersion,
      preferredName: preferredName,
    );
    await setLastBackupNow();
    return export;
  }

  Future<File> safetyBackup(String reason) async {
    return backupService.safetyBackup(
      AppData.fromJson(data.toJson()),
      reason: reason,
      appVersion: appVersion,
    );
  }

  Future<RestorePreview> inspectBackup(File file) =>
      backupService.inspect(file);

  Future<void> restoreBackup(RestorePreview preview) async {
    await _saveQueue;
    isRestoring = true;
    notifyListeners();
    try {
      final restored = await backupService.restore(preview, appVersion: appVersion);
      data = restored;
      await refreshStats();
      notifyListeners();
    } catch (error) {
      if (error is BackupException) {
        throw AppException(error.message);
      }
      throw AppException(_friendlyError(error));
    } finally {
      isRestoring = false;
      notifyListeners();
    }
  }

  T? _firstOrNull<T>(Iterable<T> values) {
    for (final value in values) {
      return value;
    }
    return null;
  }

  String _friendlyError(Object error) {
    if (error is AppException) return error.message;
    if (error is LedgerException) return error.message;
    if (error is ReceiptException) return error.message;
    if (error is BackupException) return error.message;
    return error.toString().replaceFirst('Exception: ', '');
  }
}
