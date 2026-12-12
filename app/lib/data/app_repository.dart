import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models.dart';

/// Durable, atomic JSON storage for the whole local workspace.
///
/// The data file is tiny compared with receipts, so a single snapshot document
/// keeps saves transactional while receipt binaries live beside it. A corrupt
/// primary file falls back to the previous good copy.
class AppRepository {
  AppRepository(this.root);

  final Directory root;

  Directory get receiptsDir => Directory(p.join(root.path, 'receipts'));
  Directory get reportsDir => Directory(p.join(root.path, 'reports'));
  Directory get backupsDir => Directory(p.join(root.path, 'backups'));
  Directory get profileDir => Directory(p.join(root.path, 'profile'));
  File get dataFile => File(p.join(root.path, 'data.json'));
  File get backupFile => File(p.join(root.path, 'data.json.bak'));
  File get corruptFile => File(p.join(root.path, 'data.corrupt.json'));
  File get draftExpenseFile => File(p.join(root.path, 'draft_expense.json'));

  static Future<AppRepository> open() async {
    final documents = await getApplicationDocumentsDirectory();
    final repo = AppRepository(
      Directory(p.join(documents.path, 'tour_expense_tracker')),
    );
    await repo.ensureDirectories();
    return repo;
  }

  Future<void> ensureDirectories() async {
    for (final directory in [
      root,
      receiptsDir,
      reportsDir,
      backupsDir,
      profileDir,
    ]) {
      if (!await directory.exists()) {
        await directory.create(recursive: true);
      }
    }
  }

  Future<AppData> load() async {
    await ensureDirectories();
    final primary = await _read(dataFile);
    if (primary != null) return primary;
    final fallback = await _read(backupFile);
    if (fallback != null) {
      try {
        await fallbackFileCopy();
        await backupFile.rename(dataFile.path);
      } catch (_) {
        // The fallback is still usable in memory even if it cannot be promoted.
      }
      return fallback;
    }
    return AppData.empty();
  }

  Future<AppData?> _read(File file) async {
    if (!await file.exists()) return null;
    try {
      final raw = await file.readAsString();
      if (raw.trim().isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final data = AppData.fromJson(decoded);
      if (data.schemaVersion > 1) return null;
      _repairReferences(data);
      return data;
    } catch (_) {
      try {
        if (await file.exists()) {
          await file.copy(corruptFile.path);
        }
      } catch (_) {}
      return null;
    }
  }

  void _repairReferences(AppData data) {
    final ids = data.tours.map((tour) => tour.id).toSet();
    if (data.settings.activeTourId == null ||
        !ids.contains(data.settings.activeTourId)) {
      final active = data.tours.where((tour) => tour.isActive).toList();
      data.settings.activeTourId =
          active.isNotEmpty ? active.first.id : (data.tours.isNotEmpty ? data.tours.first.id : null);
    }
    for (final tour in data.tours) {
      if (tour.expenses.isEmpty) continue;
      final expenseIds = tour.expenses.map((expense) => expense.id).toSet();
      if (expenseIds.length == tour.expenses.length) continue;
      final seen = <String>{};
      final unique = <Expense>[];
      for (final expense in tour.expenses) {
        if (seen.add(expense.id)) unique.add(expense);
      }
      tour.expenses = unique;
      tour.updatedAt = DateTime.now();
    }
  }

  Future<File> fallbackFileCopy() async {
    if (!await dataFile.exists()) return dataFile;
    try {
      await dataFile.copy(corruptFile.path);
    } catch (_) {}
    return dataFile;
  }

  Future<void> save(AppData data) async {
    await ensureDirectories();
    final payload = const JsonEncoder.withIndent('  ').convert(data.toJson());
    final temp = File('${dataFile.path}.tmp');
    await temp.writeAsString(payload, flush: true);

    if (await backupFile.exists()) {
      try {
        await backupFile.delete();
      } catch (_) {}
    }
    if (await dataFile.exists()) {
      try {
        await dataFile.rename(backupFile.path);
      } catch (_) {
        try {
          await dataFile.copy(backupFile.path);
          await dataFile.delete();
        } catch (_) {}
      }
    }
    try {
      await temp.rename(dataFile.path);
    } catch (_) {
      await temp.copy(dataFile.path);
      try {
        await temp.delete();
      } catch (_) {}
    }
  }

  Future<File> writeReport(String reportNumber, List<int> bytes) async {
    await reportsDir.create(recursive: true);
    final safeName = reportNumber.replaceAll(RegExp(r'[^A-Za-z0-9 _.-]'), '_');
    final file = File(p.join(reportsDir.path, '$safeName.pdf'));
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  Future<File> writeTempFile(String name, List<int> bytes) async {
    final tempDir = await getTemporaryDirectory();
    final folder = Directory(p.join(tempDir.path, 'tour_expense_exports'));
    await folder.create(recursive: true);
    final file = File(p.join(folder.path, name));
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  Future<File?> resolveRelative(String relativePath) async {
    if (relativePath.trim().isEmpty) return null;
    final normalized = relativePath.replaceAll('\\', '/');
    if (normalized.contains('..') || normalized.startsWith('/')) return null;
    final file = File(p.joinAll([root.path, ...normalized.split('/')]));
    return await file.exists() ? file : null;
  }

  Future<int> directorySize(Directory directory) async {
    if (!await directory.exists()) return 0;
    var total = 0;
    await for (final entity in directory.list(recursive: true, followLinks: false)) {
      if (entity is File) {
        try {
          total += await entity.length();
        } catch (_) {}
      }
    }
    return total;
  }

  Future<Map<String, int>> storageStats() async {
    return {
      'receiptsBytes': await directorySize(receiptsDir),
      'reportsBytes': await directorySize(reportsDir),
    };
  }

  Future<Map<String, dynamic>?> loadExpenseDraft() async {
    if (!await draftExpenseFile.exists()) return null;
    try {
      final raw = await draftExpenseFile.readAsString();
      if (raw.trim().isEmpty) return null;
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> saveExpenseDraft(Map<String, dynamic> draft) async {
    await ensureDirectories();
    await draftExpenseFile.writeAsString(jsonEncode(draft), flush: true);
  }

  Future<void> clearExpenseDraft() async {
    try {
      if (await draftExpenseFile.exists()) await draftExpenseFile.delete();
    } catch (_) {}
  }

  Future<void> dispose() async {}
}
