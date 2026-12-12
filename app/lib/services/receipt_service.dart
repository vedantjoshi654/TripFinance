import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:cross_file/cross_file.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

import '../data/app_repository.dart';
import '../models.dart';

class ReceiptException implements Exception {
  const ReceiptException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Copies picked files into app-private storage so receipts survive cache
/// eviction and can be included in backups. Applies EXIF orientation baking
/// and bounding-box compression in a background isolate so receipts stay
/// upright and memory-safe.
class ReceiptService {
  ReceiptService(this.repository);

  final AppRepository repository;

  static const int maxReceiptBytes = 20 * 1024 * 1024;
  static const int maxImageEdge = 1800;

  Future<Receipt> importReceipt({
    required XFile source,
    required String tourId,
    required String receiptId,
  }) async {
    final raw = await source.readAsBytes();
    if (raw.isEmpty) {
      throw const ReceiptException('The selected file is empty.');
    }
    if (raw.length > maxReceiptBytes) {
      throw const ReceiptException('Receipt images must be under 20 MB.');
    }
    final originalExt = _extensionFor(source.name, raw);
    final processed = await Isolate.run(
      () => _normalizeImage(raw, originalExt),
      debugName: 'normalize-receipt',
    );
    final folder = Directory(p.join(repository.receiptsDir.path, tourId));
    await folder.create(recursive: true);
    final fileName = '$receiptId.${processed.extension}';
    final file = File(p.join(folder.path, fileName));
    await file.writeAsBytes(processed.bytes, flush: true);
    return Receipt(
      id: receiptId,
      relativePath: 'receipts/$tourId/$fileName',
      originalName: source.name,
      mimeType: _mimeFor(processed.extension),
      sizeBytes: processed.bytes.length,
      width: processed.width,
      height: processed.height,
    );
  }

  Future<String?> importLogo(XFile source) async {
    final raw = await source.readAsBytes();
    if (raw.isEmpty) {
      throw const ReceiptException('The selected image is empty.');
    }
    if (raw.length > maxReceiptBytes) {
      throw const ReceiptException('The logo must be under 20 MB.');
    }
    final originalExt = _extensionFor(source.name, raw);
    final processed = await Isolate.run(
      () => _normalizeLogo(raw, originalExt),
      debugName: 'normalize-logo',
    );
    final folder = repository.profileDir;
    await folder.create(recursive: true);
    for (final existing in await folder.list().toList()) {
      if (existing is File && existing.path.contains('logo.')) {
        try {
          await existing.delete();
        } catch (_) {}
      }
    }
    final file = File(p.join(folder.path, 'logo.${processed.extension}'));
    await file.writeAsBytes(processed.bytes, flush: true);
    return 'profile/logo.${processed.extension}';
  }

  static ({Uint8List bytes, String extension, int width, int height}) _normalizeImage(
    Uint8List raw,
    String fallbackExtension,
  ) {
    try {
      final decoded = img.decodeImage(raw);
      if (decoded == null) {
        return (bytes: raw, extension: fallbackExtension, width: 0, height: 0);
      }
      var baked = img.bakeOrientation(decoded);
      if (baked.width > maxImageEdge || baked.height > maxImageEdge) {
        baked = baked.width >= baked.height
            ? img.copyResize(baked, width: maxImageEdge)
            : img.copyResize(baked, height: maxImageEdge);
      }
      final encoded = Uint8List.fromList(img.encodeJpg(baked, quality: 86));
      return (
        bytes: encoded,
        extension: 'jpg',
        width: baked.width,
        height: baked.height,
      );
    } catch (_) {
      return (bytes: raw, extension: fallbackExtension, width: 0, height: 0);
    }
  }

  static ({Uint8List bytes, String extension, int width, int height}) _normalizeLogo(
    Uint8List raw,
    String fallbackExtension,
  ) {
    try {
      final decoded = img.decodeImage(raw);
      if (decoded == null) {
        return (bytes: raw, extension: fallbackExtension, width: 0, height: 0);
      }
      var baked = img.bakeOrientation(decoded);
      if (baked.width > 640 || baked.height > 640) {
        baked = baked.width >= baked.height
            ? img.copyResize(baked, width: 640)
            : img.copyResize(baked, height: 640);
      }
      final encoded = Uint8List.fromList(img.encodePng(baked));
      return (
        bytes: encoded,
        extension: 'png',
        width: baked.width,
        height: baked.height,
      );
    } catch (_) {
      return (bytes: raw, extension: fallbackExtension, width: 0, height: 0);
    }
  }

  Future<File?> resolve(String relativePath) =>
      repository.resolveRelative(relativePath);

  Future<void> delete(String relativePath) async {
    final file = await resolve(relativePath);
    if (file == null) return;
    try {
      await file.delete();
    } catch (_) {}
  }

  Future<void> deleteTourReceipts(String tourId) async {
    final folder = Directory(p.join(repository.receiptsDir.path, tourId));
    if (!await folder.exists()) return;
    try {
      await folder.delete(recursive: true);
    } catch (_) {}
  }

  static String _mimeFor(String extension) => switch (extension) {
    'png' => 'image/png',
    'webp' => 'image/webp',
    'heic' => 'image/heic',
    'gif' => 'image/gif',
    _ => 'image/jpeg',
  };

  static String _extensionFor(String name, List<int> bytes) {
    final candidate = p.extension(name).replaceFirst('.', '').toLowerCase();
    if (const {'jpg', 'jpeg', 'png', 'webp', 'heic', 'gif'}.contains(candidate)) {
      return candidate == 'jpeg' ? 'jpg' : candidate;
    }
    if (bytes.length >= 4) {
      if (bytes[0] == 0xFF && bytes[1] == 0xD8) return 'jpg';
      if (bytes[0] == 0x89 && bytes[1] == 0x50) return 'png';
      if (bytes[0] == 0x52 && bytes[1] == 0x49) return 'webp';
    }
    return 'jpg';
  }
}
