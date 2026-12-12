import 'dart:math';

import 'core/dates.dart';

enum ExpenseCategory {
  breakfast('breakfast', 'Breakfast', false),
  lunch('lunch', 'Lunch', false),
  dinner('dinner', 'Dinner', false),
  teaSnacks('tea_snacks', 'Tea & Snacks', false),
  water('water', 'Water', false),
  drinks('drinks', 'Drinks', false),
  localConveyance('local_conveyance', 'Local Conveyance', true),
  busTrainFlight('bus_train_flight', 'Bus / Train / Flight', true),
  hotel('hotel', 'Hotel / Stay', false),
  parkingToll('parking_toll', 'Parking / Toll', true),
  fuel('fuel', 'Fuel', true),
  other('other', 'Other', false);

  const ExpenseCategory(this.code, this.label, this.isConveyance);

  final String code;
  final String label;
  final bool isConveyance;

  static ExpenseCategory fromCode(String? code) {
    return ExpenseCategory.values.firstWhere(
      (category) => category.code == code,
      orElse: () => ExpenseCategory.other,
    );
  }
}

enum PaymentMethod {
  cash('cash', 'Cash'),
  upi('upi', 'UPI'),
  card('card', 'Card'),
  bankTransfer('bank_transfer', 'Bank transfer'),
  other('other', 'Other');

  const PaymentMethod(this.code, this.label);

  final String code;
  final String label;

  static PaymentMethod fromCode(String? code) {
    return PaymentMethod.values.firstWhere(
      (method) => method.code == code,
      orElse: () => PaymentMethod.cash,
    );
  }
}

enum TourStatus {
  active('active', 'Active'),
  completed('completed', 'Completed');

  const TourStatus(this.code, this.label);

  final String code;
  final String label;

  static TourStatus fromCode(String? code) =>
      code == 'completed' ? TourStatus.completed : TourStatus.active;
}

String newId() {
  final random = Random.secure();
  final suffix = List.generate(6, (_) => random.nextInt(36))
      .map((value) => value.toRadixString(36))
      .join();
  return '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}-$suffix';
}

int _asInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse('$value') ?? 0;
}

String _asString(dynamic value) => value is String ? value : '';

bool _asBool(dynamic value) => value == true || value == 1 || value == 'true';

class Profile {
  Profile({
    this.employeeName = '',
    this.employeeCode = '',
    this.designation = '',
    this.department = '',
    this.companyName = '',
    this.companyAddress = '',
    this.logoPath,
  });

  String employeeName;
  String employeeCode;
  String designation;
  String department;
  String companyName;
  String companyAddress;
  String? logoPath;

  bool get isExportReady =>
      employeeName.trim().isNotEmpty && companyName.trim().isNotEmpty;

  String get initials {
    final name = employeeName.trim();
    if (name.isEmpty) return 'TE';
    final parts = name.split(RegExp(r'\s+'));
    if (parts.length == 1) {
      return parts.first.substring(0, min(2, parts.first.length)).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  Map<String, dynamic> toJson() => {
    'employeeName': employeeName,
    'employeeCode': employeeCode,
    'designation': designation,
    'department': department,
    'companyName': companyName,
    'companyAddress': companyAddress,
    'logoPath': logoPath,
  };

  factory Profile.fromJson(Map<String, dynamic>? json) => Profile(
    employeeName: _asString(json?['employeeName']),
    employeeCode: _asString(json?['employeeCode']),
    designation: _asString(json?['designation']),
    department: _asString(json?['department']),
    companyName: _asString(json?['companyName']),
    companyAddress: _asString(json?['companyAddress']),
    logoPath: json?['logoPath'] == null ? null : _asString(json?['logoPath']),
  );
}

class Advance {
  Advance({
    String? id,
    required this.amountPaise,
    required this.date,
    this.method = PaymentMethod.cash,
    this.reference = '',
    this.note = '',
    DateTime? createdAt,
  }) : id = id ?? newId(),
       createdAt = createdAt ?? DateTime.now();

  String id;
  int amountPaise;
  String date;
  PaymentMethod method;
  String reference;
  String note;
  DateTime createdAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'amountPaise': amountPaise,
    'date': date,
    'method': method.code,
    'reference': reference,
    'note': note,
    'createdAt': createdAt.toIso8601String(),
  };

  factory Advance.fromJson(Map<String, dynamic> json) => Advance(
    id: _asString(json['id']),
    amountPaise: _asInt(json['amountPaise']),
    date: _asString(json['date']),
    method: PaymentMethod.fromCode(_asString(json['method'])),
    reference: _asString(json['reference']),
    note: _asString(json['note']),
    createdAt: DateTime.tryParse(_asString(json['createdAt'])) ?? DateTime.now(),
  );
}

class Receipt {
  Receipt({
    String? id,
    required this.relativePath,
    this.originalName = '',
    this.mimeType = 'image/jpeg',
    this.sizeBytes = 0,
    this.width = 0,
    this.height = 0,
    DateTime? createdAt,
  }) : id = id ?? newId(),
       createdAt = createdAt ?? DateTime.now();

  String id;
  String relativePath;
  String originalName;
  String mimeType;
  int sizeBytes;
  int width;
  int height;
  DateTime createdAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'relativePath': relativePath,
    'originalName': originalName,
    'mimeType': mimeType,
    'sizeBytes': sizeBytes,
    'width': width,
    'height': height,
    'createdAt': createdAt.toIso8601String(),
  };

  factory Receipt.fromJson(Map<String, dynamic> json) => Receipt(
    id: _asString(json['id']),
    relativePath: _asString(json['relativePath']),
    originalName: _asString(json['originalName']),
    mimeType: _asString(json['mimeType']).isEmpty
        ? 'image/jpeg'
        : _asString(json['mimeType']),
    sizeBytes: _asInt(json['sizeBytes']),
    width: _asInt(json['width']),
    height: _asInt(json['height']),
    createdAt: DateTime.tryParse(_asString(json['createdAt'])) ?? DateTime.now(),
  );
}

class Refund {
  Refund({
    String? id,
    required this.amountPaise,
    required this.date,
    this.reason = '',
    DateTime? createdAt,
  }) : id = id ?? newId(),
       createdAt = createdAt ?? DateTime.now();

  String id;
  int amountPaise;
  String date;
  String reason;
  DateTime createdAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'amountPaise': amountPaise,
    'date': date,
    'reason': reason,
    'createdAt': createdAt.toIso8601String(),
  };

  factory Refund.fromJson(Map<String, dynamic> json) => Refund(
    id: _asString(json['id']),
    amountPaise: _asInt(json['amountPaise']),
    date: _asString(json['date']),
    reason: _asString(json['reason']),
    createdAt: DateTime.tryParse(_asString(json['createdAt'])) ?? DateTime.now(),
  );
}

class Expense {
  Expense({
    String? id,
    required this.date,
    this.time = '',
    required this.category,
    required this.amountPaise,
    this.description = '',
    this.merchant = '',
    this.paymentMethod = PaymentMethod.cash,
    this.billRef = '',
    this.notes = '',
    this.fromLocation = '',
    this.toLocation = '',
    this.transportMode = '',
    this.vehicleRef = '',
    List<Receipt>? receipts,
    List<Refund>? refunds,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : id = id ?? newId(),
       receipts = receipts ?? <Receipt>[],
       refunds = refunds ?? <Refund>[],
       createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now();

  String id;
  String date;
  String time;
  ExpenseCategory category;
  int amountPaise;
  String description;
  String merchant;
  PaymentMethod paymentMethod;
  String billRef;
  String notes;
  String fromLocation;
  String toLocation;
  String transportMode;
  String vehicleRef;
  List<Receipt> receipts;
  List<Refund> refunds;
  DateTime createdAt;
  DateTime updatedAt;

  int get refundedPaise =>
      refunds.fold(0, (total, refund) => total + refund.amountPaise);

  int get remainingRefundablePaise =>
      max(0, amountPaise - refundedPaise);

  String get title {
    if (description.trim().isNotEmpty) return description.trim();
    if (merchant.trim().isNotEmpty) return merchant.trim();
    return category.label;
  }

  String get receiptLabel {
    if (receipts.isEmpty) return 'No receipt';
    return receipts.length == 1 ? '1 receipt' : '${receipts.length} receipts';
  }

  String get conveyanceLabel {
    final from = fromLocation.trim();
    final to = toLocation.trim();
    final route = (from.isNotEmpty && to.isNotEmpty)
        ? '$from → $to'
        : (from.isNotEmpty ? 'From $from' : (to.isNotEmpty ? 'To $to' : ''));
    return [
      if (route.isNotEmpty) route,
      if (transportMode.trim().isNotEmpty) transportMode.trim(),
      if (vehicleRef.trim().isNotEmpty) vehicleRef.trim(),
    ].join(' · ');
  }

  String get particularsSummary {
    final parts = <String>[
      if (description.trim().isNotEmpty) description.trim(),
      if (merchant.trim().isNotEmpty) merchant.trim(),
      if (category.isConveyance && conveyanceLabel.isNotEmpty) conveyanceLabel,
    ];
    return parts.isEmpty ? category.label : parts.join(' · ');
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'date': date,
    'time': time,
    'category': category.code,
    'amountPaise': amountPaise,
    'description': description,
    'merchant': merchant,
    'paymentMethod': paymentMethod.code,
    'billRef': billRef,
    'notes': notes,
    'fromLocation': fromLocation,
    'toLocation': toLocation,
    'transportMode': transportMode,
    'vehicleRef': vehicleRef,
    'receipts': receipts.map((receipt) => receipt.toJson()).toList(),
    'refunds': refunds.map((refund) => refund.toJson()).toList(),
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory Expense.fromJson(Map<String, dynamic> json) => Expense(
    id: _asString(json['id']),
    date: _asString(json['date']),
    time: _asString(json['time']),
    category: ExpenseCategory.fromCode(_asString(json['category'])),
    amountPaise: _asInt(json['amountPaise']),
    description: _asString(json['description']),
    merchant: _asString(json['merchant']),
    paymentMethod: PaymentMethod.fromCode(_asString(json['paymentMethod'])),
    billRef: _asString(json['billRef']),
    notes: _asString(json['notes']),
    fromLocation: _asString(json['fromLocation']),
    toLocation: _asString(json['toLocation']),
    transportMode: _asString(json['transportMode']),
    vehicleRef: _asString(json['vehicleRef']),
    receipts: (json['receipts'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(Receipt.fromJson)
        .toList(),
    refunds: (json['refunds'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(Refund.fromJson)
        .toList(),
    createdAt: DateTime.tryParse(_asString(json['createdAt'])) ?? DateTime.now(),
    updatedAt: DateTime.tryParse(_asString(json['updatedAt'])) ?? DateTime.now(),
  );
}

class Tour {
  Tour({
    String? id,
    required this.title,
    required this.destination,
    required this.purpose,
    required this.startDate,
    required this.endDate,
    this.projectRef = '',
    this.notes = '',
    this.status = TourStatus.active,
    this.dailyBudgetPaise,
    List<Advance>? advances,
    List<Expense>? expenses,
    DateTime? createdAt,
    DateTime? updatedAt,
    this.completedAt,
  }) : id = id ?? newId(),
       advances = advances ?? <Advance>[],
       expenses = expenses ?? <Expense>[],
       createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now();

  String id;
  String title;
  String destination;
  String purpose;
  String startDate;
  String endDate;
  String projectRef;
  String notes;
  TourStatus status;
  int? dailyBudgetPaise;
  List<Advance> advances;
  List<Expense> expenses;
  DateTime createdAt;
  DateTime updatedAt;
  DateTime? completedAt;

  bool get isActive => status == TourStatus.active;

  String get dateRangeLabel =>
      '${formatDateShort(startDate)} – ${formatDateShort(endDate)}';

  int get dayCount => inclusiveDays(startDate, endDate);

  String get primaryLabel =>
      destination.trim().isNotEmpty ? destination : title;

  Iterable<Refund> get allRefunds =>
      expenses.expand((expense) => expense.refunds);

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'destination': destination,
    'purpose': purpose,
    'startDate': startDate,
    'endDate': endDate,
    'projectRef': projectRef,
    'notes': notes,
    'status': status.code,
    'dailyBudgetPaise': dailyBudgetPaise,
    'advances': advances.map((advance) => advance.toJson()).toList(),
    'expenses': expenses.map((expense) => expense.toJson()).toList(),
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'completedAt': completedAt?.toIso8601String(),
  };

  factory Tour.fromJson(Map<String, dynamic> json) => Tour(
    id: _asString(json['id']),
    title: _asString(json['title']),
    destination: _asString(json['destination']),
    purpose: _asString(json['purpose']),
    startDate: _asString(json['startDate']),
    endDate: _asString(json['endDate']),
    projectRef: _asString(json['projectRef']),
    notes: _asString(json['notes']),
    status: TourStatus.fromCode(_asString(json['status'])),
    dailyBudgetPaise: json['dailyBudgetPaise'] == null
        ? null
        : _asInt(json['dailyBudgetPaise']),
    advances: (json['advances'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(Advance.fromJson)
        .toList(),
    expenses: (json['expenses'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(Expense.fromJson)
        .toList(),
    createdAt: DateTime.tryParse(_asString(json['createdAt'])) ?? DateTime.now(),
    updatedAt: DateTime.tryParse(_asString(json['updatedAt'])) ?? DateTime.now(),
    completedAt: DateTime.tryParse(_asString(json['completedAt'])),
  );
}

class ReportRecord {
  ReportRecord({
    String? id,
    required this.tourId,
    required this.reportNumber,
    required this.scope,
    this.style = 'simple',
    required this.periodStart,
    required this.periodEnd,
    required this.generatedAt,
    required this.includeReceipts,
    required this.relativePath,
    required this.pageCount,
    required this.givenPaise,
    required this.grossPaise,
    required this.refundsPaise,
    required this.spentPaise,
    required this.remainingPaise,
    this.missingReceiptCount = 0,
  }) : id = id ?? newId();

  String id;
  String tourId;
  String reportNumber;
  String scope;
  String style;
  String periodStart;
  String periodEnd;
  DateTime generatedAt;
  bool includeReceipts;
  String relativePath;
  int pageCount;
  int givenPaise;
  int grossPaise;
  int refundsPaise;
  int spentPaise;
  int remainingPaise;
  int missingReceiptCount;

  String get scopeLabel => switch (scope) {
    'day' => 'Day statement',
    'range' => 'Period statement',
    _ => 'Complete tour',
  };

  Map<String, dynamic> toJson() => {
    'id': id,
    'tourId': tourId,
    'reportNumber': reportNumber,
    'scope': scope,
    'style': style,
    'periodStart': periodStart,
    'periodEnd': periodEnd,
    'generatedAt': generatedAt.toIso8601String(),
    'includeReceipts': includeReceipts,
    'relativePath': relativePath,
    'pageCount': pageCount,
    'givenPaise': givenPaise,
    'grossPaise': grossPaise,
    'refundsPaise': refundsPaise,
    'spentPaise': spentPaise,
    'remainingPaise': remainingPaise,
    'missingReceiptCount': missingReceiptCount,
  };

  factory ReportRecord.fromJson(Map<String, dynamic> json) => ReportRecord(
    id: _asString(json['id']),
    tourId: _asString(json['tourId']),
    reportNumber: _asString(json['reportNumber']),
    scope: _asString(json['scope']),
    style: _asString(json['style']).isEmpty
        ? 'simple'
        : _asString(json['style']),
    periodStart: _asString(json['periodStart']),
    periodEnd: _asString(json['periodEnd']),
    generatedAt:
        DateTime.tryParse(_asString(json['generatedAt'])) ?? DateTime.now(),
    includeReceipts: _asBool(json['includeReceipts']),
    relativePath: _asString(json['relativePath']),
    pageCount: _asInt(json['pageCount']),
    givenPaise: _asInt(json['givenPaise']),
    grossPaise: _asInt(json['grossPaise']),
    refundsPaise: _asInt(json['refundsPaise']),
    spentPaise: _asInt(json['spentPaise']),
    remainingPaise: _asInt(json['remainingPaise']),
    missingReceiptCount: _asInt(json['missingReceiptCount']),
  );
}

class AppSettings {
  AppSettings({
    this.activeTourId,
    this.onboardingComplete = false,
    this.defaultPaymentMethod = PaymentMethod.cash,
    this.includeReceiptsByDefault = true,
    this.reduceMotion = false,
    this.haptics = true,
    this.themeMode = 'light',
    List<String>? favoriteCategories,
    this.lastBackupAt,
  }) : favoriteCategories =
           favoriteCategories ??
           [
             'water',
             'tea_snacks',
             'lunch',
             'local_conveyance',
             'dinner',
             'drinks',
           ];

  String? activeTourId;
  bool onboardingComplete;
  PaymentMethod defaultPaymentMethod;
  bool includeReceiptsByDefault;
  bool reduceMotion;
  bool haptics;
  String themeMode; // system, light, dark
  List<String> favoriteCategories;
  DateTime? lastBackupAt;

  Map<String, dynamic> toJson() => {
    'activeTourId': activeTourId,
    'onboardingComplete': onboardingComplete,
    'defaultPaymentMethod': defaultPaymentMethod.code,
    'includeReceiptsByDefault': includeReceiptsByDefault,
    'reduceMotion': reduceMotion,
    'haptics': haptics,
    'themeMode': themeMode,
    'favoriteCategories': favoriteCategories,
    'lastBackupAt': lastBackupAt?.toIso8601String(),
  };

  factory AppSettings.fromJson(Map<String, dynamic>? json) => AppSettings(
    activeTourId: json?['activeTourId'] == null
        ? null
        : _asString(json!['activeTourId']),
    onboardingComplete: _asBool(json?['onboardingComplete']),
    defaultPaymentMethod: PaymentMethod.fromCode(
      _asString(json?['defaultPaymentMethod']),
    ),
    includeReceiptsByDefault: json?['includeReceiptsByDefault'] == null
        ? true
        : _asBool(json!['includeReceiptsByDefault']),
    reduceMotion: _asBool(json?['reduceMotion']),
    haptics: json?['haptics'] == null ? true : _asBool(json!['haptics']),
    themeMode: _asString(json?['themeMode']).isEmpty
        ? 'light'
        : _asString(json!['themeMode']),
    favoriteCategories:
        (json?['favoriteCategories'] as List<dynamic>?)
            ?.whereType<String>()
            .toList() ??
        [
          'water',
          'tea_snacks',
          'lunch',
          'local_conveyance',
          'dinner',
          'drinks',
        ],
    lastBackupAt: DateTime.tryParse(_asString(json?['lastBackupAt'])),
  );
}

class AppData {
  AppData({
    this.schemaVersion = 1,
    Profile? profile,
    List<Tour>? tours,
    List<ReportRecord>? reports,
    AppSettings? settings,
  }) : profile = profile ?? Profile(),
       tours = tours ?? <Tour>[],
       reports = reports ?? <ReportRecord>[],
       settings = settings ?? AppSettings();

  int schemaVersion;
  Profile profile;
  List<Tour> tours;
  List<ReportRecord> reports;
  AppSettings settings;

  Tour? get activeTour {
    if (tours.isEmpty) return null;
    final id = settings.activeTourId;
    if (id != null) {
      for (final tour in tours) {
        if (tour.id == id) return tour;
      }
    }
    final active = tours.where((tour) => tour.isActive).toList();
    if (active.isNotEmpty) return active.first;
    return tours.first;
  }

  Tour? tourById(String id) {
    for (final tour in tours) {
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

  Map<String, dynamic> toJson() => {
    'schemaVersion': schemaVersion,
    'profile': profile.toJson(),
    'tours': tours.map((tour) => tour.toJson()).toList(),
    'reports': reports.map((report) => report.toJson()).toList(),
    'settings': settings.toJson(),
  };

  factory AppData.fromJson(Map<String, dynamic> json) => AppData(
    schemaVersion: json['schemaVersion'] is int ? json['schemaVersion'] as int : 1,
    profile: Profile.fromJson(
      (json['profile'] as Map<String, dynamic>?) ?? const {},
    ),
    tours: (json['tours'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(Tour.fromJson)
        .toList(),
    reports: (json['reports'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(ReportRecord.fromJson)
        .toList(),
    settings: AppSettings.fromJson(
      (json['settings'] as Map<String, dynamic>?) ?? const {},
    ),
  );

  factory AppData.empty() => AppData();
}
