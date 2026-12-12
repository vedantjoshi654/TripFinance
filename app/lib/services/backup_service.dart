import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import '../core/ledger.dart';
import '../data/app_repository.dart';
import '../models.dart';

class BackupException implements Exception {
  const BackupException(this.message);
  final String message;
  @override
  String toString() => message;
}

class BackupExport {
  const BackupExport({
    required this.file,
    required this.bytes,
    required this.missingReceipts,
    required this.receiptCount,
  });

  final File file;
  final Uint8List bytes;
  final int missingReceipts;
  final int receiptCount;
}

class BackupManifest {
  const BackupManifest({
    required this.formatVersion,
    required this.schemaVersion,
    required this.appVersion,
    required this.createdAt,
    required this.tourCount,
    required this.expenseCount,
    required this.receiptCount,
    required this.dataSha256,
    required this.files,
  });

  final int formatVersion;
  final int schemaVersion;
  final String appVersion;
  final DateTime createdAt;
  final int tourCount;
  final int expenseCount;
  final int receiptCount;
  final String dataSha256;
  final Map<String, String> files;

  Map<String, dynamic> toJson() => {
    'format': 'tour-expense-backup',
    'formatVersion': formatVersion,
    'schemaVersion': schemaVersion,
    'appVersion': appVersion,
    'createdAt': createdAt.toIso8601String(),
    'tourCount': tourCount,
    'expenseCount': expenseCount,
    'receiptCount': receiptCount,
    'dataSha256': dataSha256,
    'files': files,
  };

  factory BackupManifest.fromJson(Map<String, dynamic> json) {
    if (json['format'] != 'tour-expense-backup') {
      throw const BackupException('This is not a Tour Expense backup.');
    }
    final version = _int(json['formatVersion']);
    if (version > 1) {
      throw const BackupException(
        'This backup was made by a newer app version. Update the app first.',
      );
    }
    final rawFiles = json['files'];
    final files = <String, String>{};
    if (rawFiles is Map) {
      rawFiles.forEach((key, value) {
        if (value is Map && value['sha256'] is String) {
          files['$key'] = value['sha256'] as String;
        }
      });
    }
    return BackupManifest(
      formatVersion: version,
      schemaVersion: _int(json['schemaVersion']),
      appVersion: '${json['appVersion'] ?? 'unknown'}',
      createdAt:
          DateTime.tryParse('${json['createdAt'] ?? ''}') ?? DateTime.now(),
      tourCount: _int(json['tourCount']),
      expenseCount: _int(json['expenseCount']),
      receiptCount: _int(json['receiptCount']),
      dataSha256: '${json['dataSha256'] ?? ''}',
      files: files,
    );
  }

  static int _int(dynamic value) =>
      value is int ? value : int.tryParse('$value') ?? 0;
}

class RestorePreview {
  const RestorePreview({
    required this.file,
    required this.data,
    required this.manifest,
    required this.missingReceipts,
    required this.badReceipts,
    required this.dateIssues,
    required this.receiptBytes,
  });

  final File file;
  final AppData data;
  final BackupManifest manifest;
  final List<String> missingReceipts;
  final List<String> badReceipts;
  final List<String> dateIssues;
  final int receiptBytes;

  int get expenseCount => data.tours.fold<int>(
    0,
    (sum, tour) => sum + tour.expenses.length,
  );
  int get advanceCount => data.tours.fold<int>(
    0,
    (sum, tour) => sum + tour.advances.length,
  );
  int get receiptCount => data.tours.fold<int>(
    0,
    (sum, tour) => sum + tour.expenses.fold<int>(
      0,
      (inner, expense) => inner + expense.receipts.length,
    ),
  );
  bool get hasWarnings =>
      missingReceipts.isNotEmpty || badReceipts.isNotEmpty || dateIssues.isNotEmpty;
}

/// ZIP backup and restore with schema checks, checksums, path traversal
/// protection and a safety snapshot before a restore is applied.
class BackupService {
  BackupService(this.repository);

  final AppRepository repository;

  static const int _maxBackupBytes = 250 * 1024 * 1024;
  static const int _maxUncompressedBytes = 1024 * 1024 * 1024;
  static const int _maxEntries = 10000;

  Future<BackupExport> export(
    AppData data, {
    String appVersion = '1.0.0',
    String? preferredName,
  }) async {
    final built = await _encode(data, appVersion: appVersion);
    final stamp = _stamp(DateTime.now());
    final file = await repository.writeTempFile(
      preferredName ?? 'tour-expense-backup-$stamp.zip',
      built.bytes,
    );
    return BackupExport(
      file: file,
      bytes: built.bytes,
      missingReceipts: built.missingReceipts,
      receiptCount: built.receiptCount,
    );
  }

  Future<File> safetyBackup(
    AppData data, {
    required String reason,
    String appVersion = '1.0.0',
  }) async {
    final built = await _encode(data, appVersion: appVersion);
    await repository.backupsDir.create(recursive: true);
    final file = File(
      p.join(
        repository.backupsDir.path,
        '${_stamp(DateTime.now())}-$reason.zip',
      ),
    );
    await file.writeAsBytes(built.bytes, flush: true);
    await _pruneSafetyBackups();
    return file;
  }

  Future<void> _pruneSafetyBackups() async {
    try {
      final files = await repository.backupsDir
          .list()
          .where((entity) => entity is File && entity.path.endsWith('.zip'))
          .cast<File>()
          .toList();
      files.sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
      for (var index = 8; index < files.length; index++) {
        await files[index].delete();
      }
    } catch (_) {}
  }

  Future<({Uint8List bytes, int missingReceipts, int receiptCount})> _encode(
    AppData data, {
    required String appVersion,
  }) async {
    final dataBytes = Uint8List.fromList(
      utf8.encode(const JsonEncoder.withIndent('  ').convert(data.toJson())),
    );
    final archive = Archive();
    final files = <String, Map<String, dynamic>>{};
    var missing = 0;
    var count = 0;

    final paths = <String>{};
    for (final tour in data.tours) {
      for (final expense in tour.expenses) {
        for (final receipt in expense.receipts) {
          final safe = _safeZipPath(receipt.relativePath);
          if (safe == null || !safe.startsWith('receipts/')) {
            missing++;
            continue;
          }
          if (!paths.add(safe)) continue;
          final file = await repository.resolveRelative(safe);
          if (file == null) {
            missing++;
            continue;
          }
          try {
            final bytes = await file.readAsBytes();
            archive.addFile(ArchiveFile.bytes(safe, bytes));
            files[safe] = {
              'sha256': sha256.convert(bytes).toString(),
              'size': bytes.length,
            };
            count++;
          } catch (_) {
            missing++;
          }
        }
      }
    }

    if (data.profile.logoPath != null && data.profile.logoPath!.isNotEmpty) {
      final safe = _safeZipPath(data.profile.logoPath!);
      if (safe != null && safe.startsWith('profile/')) {
        final file = await repository.resolveRelative(safe);
        if (file != null) {
          try {
            final bytes = await file.readAsBytes();
            archive.addFile(ArchiveFile.bytes(safe, bytes));
            files[safe] = {
              'sha256': sha256.convert(bytes).toString(),
              'size': bytes.length,
            };
          } catch (_) {}
        }
      }
    }

    final manifest = BackupManifest(
      formatVersion: 1,
      schemaVersion: data.schemaVersion,
      appVersion: appVersion,
      createdAt: DateTime.now(),
      tourCount: data.tours.length,
      expenseCount: data.tours.fold<int>(
        0,
        (sum, tour) => sum + tour.expenses.length,
      ),
      receiptCount: count,
      dataSha256: sha256.convert(dataBytes).toString(),
      files: {
        for (final entry in files.entries) entry.key: '${entry.value['sha256']}',
      },
    );
    archive.addFile(ArchiveFile.bytes('data.json', dataBytes));
    archive.addFile(
      ArchiveFile.bytes(
        'manifest.json',
        utf8.encode(const JsonEncoder.withIndent('  ').convert(manifest.toJson())),
      ),
    );

    final encoded = ZipEncoder().encodeBytes(archive);
    return (
      bytes: encoded,
      missingReceipts: missing,
      receiptCount: count,
    );
  }

  Future<RestorePreview> inspect(File file) async {
    if (!await file.exists()) {
      throw const BackupException('The selected backup file no longer exists.');
    }
    final length = await file.length();
    if (length <= 0) {
      throw const BackupException('The backup file is empty.');
    }
    if (length > _maxBackupBytes) {
      throw const BackupException('The backup file is too large to restore.');
    }

    final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(await file.readAsBytes());
    } catch (_) {
      throw const BackupException('This file is not a valid backup archive.');
    }
    if (archive.length > _maxEntries) {
      throw const BackupException('The backup contains too many files.');
    }

    final entries = <String, ArchiveFile>{};
    var totalBytes = 0;
    for (final entry in archive) {
      final safe = _safeZipPath(entry.name);
      if (safe == null) {
        throw const BackupException('The backup contains an unsafe file path.');
      }
      if (!entry.isFile) continue;
      totalBytes += entry.size;
      if (totalBytes > _maxUncompressedBytes) {
        throw const BackupException('The backup expands beyond the safe limit.');
      }
      entries[safe] = entry;
    }

    final manifestEntry = entries['manifest.json'];
    final dataEntry = entries['data.json'];
    if (manifestEntry == null || dataEntry == null) {
      throw const BackupException('The backup is missing its manifest or data.');
    }

    final BackupManifest manifest;
    try {
      manifest = BackupManifest.fromJson(
        jsonDecode(utf8.decode(manifestEntry.content)) as Map<String, dynamic>,
      );
    } catch (error) {
      throw BackupException(
        error is BackupException ? error.message : 'The backup manifest is damaged.',
      );
    }
    if (manifest.schemaVersion > 1) {
      throw const BackupException(
        'This backup uses a newer data schema and cannot be restored.',
      );
    }

    final dataBytes = dataEntry.content;
    final digest = sha256.convert(dataBytes).toString();
    if (manifest.dataSha256.isNotEmpty && digest != manifest.dataSha256) {
      throw const BackupException('The backup data failed its integrity check.');
    }

    final AppData data;
    try {
      data = AppData.fromJson(
        jsonDecode(utf8.decode(dataBytes)) as Map<String, dynamic>,
      );
      data.schemaVersion = 1;
    } catch (_) {
      throw const BackupException('The backup data could not be read.');
    }

    final missing = <String>[];
    final bad = <String>[];
    var receiptBytes = 0;
    final expected = <String>{};
    for (final tour in data.tours) {
      for (final expense in tour.expenses) {
        for (final receipt in expense.receipts) {
          final safe = _safeZipPath(receipt.relativePath);
          if (safe == null || !safe.startsWith('receipts/')) {
            bad.add(receipt.relativePath);
            continue;
          }
          expected.add(safe);
          final entry = entries[safe];
          if (entry == null) {
            missing.add(safe);
            continue;
          }
          final bytes = entry.content;
          receiptBytes += bytes.length;
          final expectedDigest = manifest.files[safe];
          if (expectedDigest != null &&
              sha256.convert(bytes).toString() != expectedDigest) {
            bad.add(safe);
          }
        }
      }
    }

    final issues = <String>[];
    for (final tour in data.tours) {
      final tourIssues = LedgerEngine.dateIssues(tour);
      issues.addAll(tourIssues.take(5));
    }

    return RestorePreview(
      file: file,
      data: data,
      manifest: manifest,
      missingReceipts: missing,
      badReceipts: bad,
      dateIssues: issues,
      receiptBytes: receiptBytes,
    );
  }

  Future<AppData> restore(RestorePreview preview, {String appVersion = '1.0.0'}) async {
    final archive = ZipDecoder().decodeBytes(await preview.file.readAsBytes());
    final entries = <String, ArchiveFile>{};
    for (final entry in archive) {
      final safe = _safeZipPath(entry.name);
      if (safe != null && entry.isFile) entries[safe] = entry;
    }

    await safetyBackup(
      AppData.fromJson(preview.data.toJson())..reports = const [],
      reason: 'pre-restore',
      appVersion: appVersion,
    );

    final stamp = DateTime.now().millisecondsSinceEpoch;
    final staging = Directory(
      p.join(repository.root.path, 'receipts_restore_$stamp'),
    );
    await staging.create(recursive: true);
    try {
      for (final tour in preview.data.tours) {
        for (final expense in tour.expenses) {
          for (final receipt in expense.receipts) {
            final safe = _safeZipPath(receipt.relativePath);
            if (safe == null || !safe.startsWith('receipts/')) continue;
            final entry = entries[safe];
            if (entry == null) continue;
            final relative = safe.substring('receipts/'.length);
            final destination = File(
              p.joinAll([staging.path, ...relative.split('/')]),
            );
            await destination.parent.create(recursive: true);
            await destination.writeAsBytes(entry.content, flush: true);
          }
        }
      }

      if (preview.data.profile.logoPath != null) {
        final safeLogo = _safeZipPath(preview.data.profile.logoPath!);
        if (safeLogo != null) {
          final entry = entries[safeLogo];
          if (entry != null) {
            final destination = File(
              p.joinAll([repository.root.path, ...safeLogo.split('/')]),
            );
            await destination.parent.create(recursive: true);
            await destination.writeAsBytes(entry.content, flush: true);
          }
        }
      }

      final oldReceipts = Directory(
        p.join(repository.root.path, 'receipts_old_$stamp'),
      );
      final hadReceipts = await repository.receiptsDir.exists();
      if (hadReceipts) {
        await repository.receiptsDir.rename(oldReceipts.path);
      }
      try {
        await staging.rename(repository.receiptsDir.path);
      } catch (_) {
        if (hadReceipts) {
          await oldReceipts.rename(repository.receiptsDir.path);
        }
        rethrow;
      }

      // Report PDFs are intentionally excluded from backups. Clear the records
      // so the UI never offers a preview of a stale or unrelated file.
      preview.data.reports = [];
      preview.data.schemaVersion = 1;
      final ids = preview.data.tours.map((tour) => tour.id).toSet();
      if (preview.data.settings.activeTourId == null ||
          !ids.contains(preview.data.settings.activeTourId)) {
        final active = preview.data.tours.where((tour) => tour.isActive).toList();
        preview.data.settings.activeTourId = active.isNotEmpty
            ? active.first.id
            : (preview.data.tours.isNotEmpty ? preview.data.tours.first.id : null);
      }
      preview.data.settings.onboardingComplete = true;
      await repository.save(preview.data);

      try {
        if (await oldReceipts.exists()) {
          await oldReceipts.delete(recursive: true);
        }
      } catch (_) {}
      try {
        final reports = await repository.reportsDir.list().toList();
        for (final entity in reports) {
          if (entity is File) await entity.delete();
        }
      } catch (_) {}
      return preview.data;
    } catch (error) {
      try {
        if (await staging.exists()) await staging.delete(recursive: true);
      } catch (_) {}
      if (error is BackupException) rethrow;
      throw BackupException('Restore failed: $error');
    }
  }

  static String? _safeZipPath(String raw) {
    var path = raw.replaceAll('\\', '/').trim();
    if (path.isEmpty) return null;
    if (path.startsWith('/') || path.contains('..') || path.contains('\u0000')) {
      return null;
    }
    while (path.startsWith('./')) {
      path = path.substring(2);
    }
    return path;
  }

  static String _stamp(DateTime value) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${value.year}${two(value.month)}${two(value.day)}-'
        '${two(value.hour)}${two(value.minute)}${two(value.second)}';
  }
}
