import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../app_scope.dart';
import '../../core/dates.dart';
import '../../services/backup_service.dart';
import '../../theme/app_theme.dart';
import '../widgets/common.dart';

Future<void> openBackupScreen(BuildContext context) async {
  await openPage(
    context,
    const BackupScreen(),
  );
}

Future<void> openPage(BuildContext context, Widget page) async {
  await Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => page),
  );
}

class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key});

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  bool _exporting = false;
  bool _inspecting = false;
  bool _restoring = false;
  RestorePreview? _preview;

  bool get _busy => _exporting || _inspecting || _restoring;

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final t = AppTokens.of(context);
    final settings = controller.settings;
    final tourCount = controller.data.tours.length;
    final expenseCount = controller.data.tours.fold<int>(
      0,
      (sum, tour) => sum + tour.expenses.length,
    );
    final receiptCount = controller.data.tours.fold<int>(
      0,
      (sum, tour) => sum + tour.expenses.fold<int>(
        0,
        (inner, expense) => inner + expense.receipts.length,
      ),
    );
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              PageHeader(
                title: 'Backup & restore',
                subtitle: 'One portable ZIP for data and receipts',
                trailing: _restoring
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : null,
              ),
              if (_restoring)
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: LinearProgressIndicator(minHeight: 2.5),
                ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 26),
                  children: [
                    _BackupHero(
                      tourCount: tourCount,
                      expenseCount: expenseCount,
                      receiptCount: receiptCount,
                    ),
                    const SizedBox(height: 20),
                    const SectionHeading(
                      title: 'Export a backup',
                      subtitle: 'Data, settings, reports and receipt images',
                    ),
                    const SizedBox(height: 10),
                    SoftCard(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              _Stat(
                                label: 'TOURS',
                                value: '$tourCount',
                                color: t.primary,
                              ),
                              _Stat(
                                label: 'EXPENSES',
                                value: '$expenseCount',
                                color: t.ink,
                              ),
                              _Stat(
                                label: 'RECEIPTS',
                                value: '$receiptCount',
                                color: t.mint,
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'The ZIP carries a manifest, a checksum, your entire JSON workspace and every attached receipt. Keep the file somewhere safe outside this phone.',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: t.muted,
                                  height: 1.5,
                                ),
                          ),
                          const SizedBox(height: 14),
                          PrimaryButton(
                            label: 'Create backup now',
                            icon: Icons.archive_outlined,
                            compact: true,
                            loading: _exporting,
                            onPressed: _busy ? null : _export,
                          ),
                          const SizedBox(height: 9),
                          Row(
                            children: [
                              Icon(
                                Icons.history_rounded,
                                size: 13,
                                color: t.faint,
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  settings.lastBackupAt == null
                                      ? 'No backup has been created yet.'
                                      : 'Last export ${formatDateTime(settings.lastBackupAt!)}. Exports are not encrypted.',
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(
                                        color: t.faint,
                                        fontSize: 8.5,
                                      ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    const SectionHeading(
                      title: 'Restore from a backup',
                      subtitle: 'Validated before anything is replaced',
                    ),
                    const SizedBox(height: 10),
                    SoftCard(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: t.amber.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(13),
                                ),
                                child: Icon(
                                  Icons.restore_rounded,
                                  size: 20,
                                  color: t.amber,
                                ),
                              ),
                              const SizedBox(width: 11),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Replaces this workspace',
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelMedium
                                          ?.copyWith(
                                            color: t.ink,
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'A safety snapshot of your current data is written before the restore is applied. You will see exactly what the backup contains first.',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: t.muted,
                                            height: 1.45,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          if (_preview != null) ...[
                            const SizedBox(height: 13),
                            _SelectedBackupCard(
                              preview: _preview!,
                              onOpen: _busy
                                  ? null
                                  : () => _showPreviewSheet(_preview!),
                              onClear: _busy
                                  ? null
                                  : () => setState(() => _preview = null),
                            ),
                          ],
                          const SizedBox(height: 14),
                          PrimaryButton(
                            label: _preview == null
                                ? 'Select a backup file'
                                : 'Review and restore',
                            icon: _preview == null
                                ? Icons.folder_open_rounded
                                : Icons.published_with_changes_rounded,
                            variant: ButtonVariant.tonal,
                            compact: true,
                            loading: _inspecting,
                            onPressed: _busy
                                ? null
                                : (_preview == null
                                    ? _pickBackup
                                    : () => _confirmRestore(_preview!)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: t.canvasAlt.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: t.border),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.lock_outline_rounded,
                            size: 17,
                            color: t.faint,
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              'Backups are ordinary ZIP files. They are not encrypted, so treat them like a folder of receipts. The app never uploads anything on its own.',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
                                    color: t.muted,
                                    height: 1.5,
                                    fontSize: 9,
                                  ),
                            ),
                          ),
                        ],
                      ),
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

  Future<void> _export() async {
    if (_busy) return;
    setState(() => _exporting = true);
    try {
      final controller = AppScope.read(context);
      final export = await controller.exportBackup();
      if (!mounted) return;
      await _showExportSheet(export);
    } catch (error) {
      if (mounted) showAppSnack(context, '$error', error: true);
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _showExportSheet(BackupExport export) async {
    final fileName = export.file.uri.pathSegments.last;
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
              const SheetTitle(
                title: 'Backup ready',
                subtitle: 'Keep a copy outside this device.',
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: t.mintSoft,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: t.mint.withValues(alpha: 0.18)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.inventory_2_outlined, size: 24, color: t.mint),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              fileName,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(sheetContext)
                                  .textTheme
                                  .labelMedium
                                  ?.copyWith(
                                    color: t.ink,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${_formatBytes(export.bytes.length)} · ${export.receiptCount} receipt${export.receiptCount == 1 ? '' : 's'} included',
                              style: Theme.of(sheetContext)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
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
              if (export.missingReceipts > 0)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 14,
                        color: t.amber,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '${export.missingReceipts} referenced receipt file${export.missingReceipts == 1 ? ' is' : 's are'} missing from storage and could not be included.',
                          style: Theme.of(sheetContext)
                              .textTheme
                              .labelSmall
                              ?.copyWith(
                                color: t.amber,
                                fontSize: 8.5,
                                height: 1.35,
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 10),
              ListTile(
                leading: const Icon(Icons.share_outlined),
                title: const Text('Share the ZIP'),
                subtitle: const Text(
                  'Send through any app on this device',
                  style: TextStyle(fontSize: 11),
                ),
                onTap: () => Navigator.of(sheetContext).pop('share'),
              ),
              ListTile(
                leading: const Icon(Icons.download_outlined),
                title: const Text('Save a copy'),
                subtitle: const Text(
                  'Choose a folder or cloud provider',
                  style: TextStyle(fontSize: 11),
                ),
                onTap: () => Navigator.of(sheetContext).pop('save'),
              ),
              ListTile(
                leading: const Icon(Icons.check_rounded),
                title: const Text('Done'),
                onTap: () => Navigator.of(sheetContext).pop(),
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
    if (!mounted) return;
    switch (action) {
      case 'share':
        await _shareBackup(export);
      case 'save':
        await _saveBackup(export, fileName);
    }
  }

  Future<void> _shareBackup(BackupExport export) async {
    try {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(export.file.path)],
          subject: 'Tour Expense backup',
          text: 'Offline backup of tours, expenses and receipts.',
        ),
      );
    } catch (error) {
      if (mounted) showAppSnack(context, 'Sharing failed: $error', error: true);
    }
  }

  Future<void> _saveBackup(BackupExport export, String fileName) async {
    try {
      final result = await FilePicker.saveFile(
        fileName: fileName,
        bytes: export.bytes,
        mimeType: 'application/zip',
        dialogTitle: 'Save $fileName',
      );
      if (!mounted) return;
      if (result != null) {
        showAppSnack(context, 'Backup saved as $fileName');
      }
    } catch (error) {
      if (mounted) {
        showAppSnack(context, 'Could not save the backup: $error', error: true);
      }
    }
  }

  Future<void> _pickBackup() async {
    if (_busy) return;
    final controller = AppScope.read(context);
    File? file;
    try {
      final picked = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['zip'],
        dialogTitle: 'Select a Tour Expense backup',
      );
      if (picked == null || !mounted) return;
      final path = picked.path;
      if (path != null) {
        file = File(path);
      } else {
        final bytes = await picked.readAsBytes();
        file = await controller.repository.writeTempFile(picked.name, bytes);
      }
    } catch (error) {
      if (mounted) {
        showAppSnack(context, 'Could not open that file: $error', error: true);
      }
      return;
    }
    if (!mounted) return;
    setState(() => _inspecting = true);
    try {
      final preview = await controller.inspectBackup(file);
      if (!mounted) return;
      setState(() {
        _preview = preview;
        _inspecting = false;
      });
      await _showPreviewSheet(preview);
    } catch (error) {
      if (!mounted) return;
      setState(() => _inspecting = false);
      if (error is BackupException) {
        await showConfirmDialog(
          context,
          title: 'Backup could not be opened',
          message: error.message,
          confirmLabel: 'OK',
          icon: Icons.error_outline_rounded,
          destructive: true,
        );
      } else {
        showAppSnack(context, '$error', error: true);
      }
    }
  }

  Future<void> _showPreviewSheet(RestorePreview preview) async {
    final confirm = await showAppSheet<bool>(
      context,
      builder: (_) => _RestoreReviewSheet(preview: preview),
    );
    if (confirm == true && mounted) {
      await _runRestore(preview);
    }
  }

  Future<void> _confirmRestore(RestorePreview preview) async {
    await _showPreviewSheet(preview);
  }

  Future<void> _runRestore(RestorePreview preview) async {
    if (_restoring) return;
    setState(() => _restoring = true);
    try {
      await AppScope.read(context).restoreBackup(preview);
      if (!mounted) return;
      setState(() {
        _restoring = false;
        _preview = null;
      });
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          final t = AppTokens.of(dialogContext);
          return AlertDialog(
            icon: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: t.mintSoft,
              ),
              child: Icon(Icons.check_rounded, color: t.mint, size: 28),
            ),
            title: const Text('Backup restored'),
            content: Text(
              '${preview.data.tours.length} tour${preview.data.tours.length == 1 ? '' : 's'}, '
              '${preview.expenseCount} expense${preview.expenseCount == 1 ? '' : 's'} and '
              '${preview.receiptCount} receipt${preview.receiptCount == 1 ? '' : 's'} are back on this device. '
              'A safety snapshot of the previous workspace was kept in local backups.',
              textAlign: TextAlign.center,
              style: Theme.of(dialogContext).textTheme.bodyMedium?.copyWith(
                    color: t.muted,
                    height: 1.5,
                  ),
            ),
            actionsAlignment: MainAxisAlignment.center,
            actions: [
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Continue'),
              ),
            ],
          );
        },
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _restoring = false);
      showAppSnack(context, '$error', error: true);
    }
  }
}

class _BackupHero extends StatelessWidget {
  const _BackupHero({
    required this.tourCount,
    required this.expenseCount,
    required this.receiptCount,
  });

  final int tourCount;
  final int expenseCount;
  final int receiptCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.11),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.shield_outlined,
                  color: Color(0xFF9FF3DA),
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Your data, portable.',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    Text(
                      'No account. No cloud requirement.',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: Colors.white.withValues(alpha: 0.55),
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          Text(
            'This workspace holds $tourCount tour${tourCount == 1 ? '' : 's'}, '
            '$expenseCount expense${expenseCount == 1 ? '' : 's'} and '
            '$receiptCount receipt image${receiptCount == 1 ? '' : 's'}. '
            'A backup keeps all of it together.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.66),
                  height: 1.5,
                ),
          ),
        ],
      ),
    );
  }
}

class _SelectedBackupCard extends StatelessWidget {
  const _SelectedBackupCard({
    required this.preview,
    required this.onOpen,
    required this.onClear,
  });

  final RestorePreview preview;
  final VoidCallback? onOpen;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final warnings = preview.hasWarnings;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: warnings ? t.amberSoft : t.mintSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: (warnings ? t.amber : t.mint).withValues(alpha: 0.22),
        ),
      ),
      child: Row(
        children: [
          Icon(
            warnings ? Icons.warning_amber_rounded : Icons.verified_outlined,
            size: 20,
            color: warnings ? t.amber : t.mint,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  preview.file.uri.pathSegments.last,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: t.ink,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                Text(
                  warnings
                      ? 'Readable, with ${_warningCount(preview)} warning${_warningCount(preview) == 1 ? '' : 's'}'
                      : '${preview.data.tours.length} tours · ${preview.expenseCount} expenses · checksum verified',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: t.muted,
                        fontSize: 8.5,
                      ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onOpen,
            icon: Icon(Icons.visibility_outlined, size: 18, color: t.muted),
            tooltip: 'Review backup',
          ),
          IconButton(
            onPressed: onClear,
            icon: Icon(Icons.close_rounded, size: 18, color: t.muted),
            tooltip: 'Clear selection',
          ),
        ],
      ),
    );
  }
}

class _RestoreReviewSheet extends StatelessWidget {
  const _RestoreReviewSheet({required this.preview});

  final RestorePreview preview;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final manifest = preview.manifest;
    final warnings = preview.hasWarnings;
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SheetHandle(),
            SheetTitle(
              title: 'Review this backup',
              subtitle: 'Made ${formatDateTime(manifest.createdAt)} · ${preview.file.uri.pathSegments.last}',
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: t.surfaceRaised,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: t.border),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            _ReviewStat(
                              label: 'TOURS',
                              value: '${preview.data.tours.length}',
                            ),
                            _ReviewStat(
                              label: 'EXPENSES',
                              value: '${preview.expenseCount}',
                            ),
                            _ReviewStat(
                              label: 'ADVANCES',
                              value: '${preview.advanceCount}',
                            ),
                            _ReviewStat(
                              label: 'RECEIPTS',
                              value: '${preview.receiptCount}',
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(Icons.info_outline_rounded, size: 12, color: t.faint),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                'Format v${manifest.formatVersion} · schema v${manifest.schemaVersion} · app ${manifest.appVersion} · receipts ${_formatBytes(preview.receiptBytes)}',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(
                                      color: t.faint,
                                      fontSize: 8,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (warnings) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: t.amberSoft,
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(
                          color: t.amber.withValues(alpha: 0.22),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.warning_amber_rounded,
                                size: 17,
                                color: t.amber,
                              ),
                              const SizedBox(width: 7),
                              Text(
                                'Warnings',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelMedium
                                    ?.copyWith(
                                      color: t.amber,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          if (preview.missingReceipts.isNotEmpty)
                            _WarningLine(
                              '${preview.missingReceipts.length} receipt file${preview.missingReceipts.length == 1 ? ' is' : 's are'} missing from the ZIP.',
                              t.amber,
                            ),
                          if (preview.badReceipts.isNotEmpty)
                            _WarningLine(
                              '${preview.badReceipts.length} receipt file${preview.badReceipts.length == 1 ? ' has' : 's have'} a failed checksum.',
                              t.amber,
                            ),
                          if (preview.dateIssues.isNotEmpty)
                            _WarningLine(
                              '${preview.dateIssues.length} date issue${preview.dateIssues.length == 1 ? '' : 's'} found in the data.',
                              t.amber,
                            ),
                          const SizedBox(height: 5),
                          Text(
                            'You can still restore. Missing images will be labelled honestly in the app and PDFs.',
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  color: t.muted,
                                  fontSize: 8.5,
                                  height: 1.4,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: t.coralSoft,
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(
                        color: t.coral.withValues(alpha: 0.16),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.swap_horiz_rounded, size: 17, color: t.coral),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Restoring replaces the current workspace. A safety backup of your existing data is created first, then this backup is validated again before it is applied.',
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  color: t.ink,
                                  fontSize: 9,
                                  height: 1.45,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  PrimaryButton(
                    label: 'Restore this backup',
                    icon: Icons.restore_rounded,
                    onPressed: () => Navigator.of(context).pop(true),
                  ),
                  const SizedBox(height: 6),
                  Center(
                    child: Text(
                      'Nothing changes until you confirm.',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: t.faint,
                            fontSize: 8.5,
                          ),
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
}

class _ReviewStat extends StatelessWidget {
  const _ReviewStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: t.ink,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 1),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: t.faint,
                  fontSize: 7.5,
                  letterSpacing: 0.4,
                ),
          ),
        ],
      ),
    );
  }
}

class _WarningLine extends StatelessWidget {
  const _WarningLine(this.text, this.color);

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Dot(color: color, size: 5),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: color,
                    fontSize: 8.5,
                    height: 1.35,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, required this.color});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                ),
          ),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: t.faint,
                  fontSize: 7.5,
                  letterSpacing: 0.5,
                ),
          ),
        ],
      ),
    );
  }
}

int _warningCount(RestorePreview preview) =>
    preview.missingReceipts.length +
    preview.badReceipts.length +
    preview.dateIssues.length;

String _formatBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}
