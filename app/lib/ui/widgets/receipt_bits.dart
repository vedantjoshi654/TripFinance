import 'dart:io';

import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../theme/app_theme.dart';
import 'common.dart';

class StoredReceiptImage extends StatefulWidget {
  const StoredReceiptImage({
    super.key,
    required this.relativePath,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius = 12,
  });

  final String relativePath;
  final double? width;
  final double? height;
  final BoxFit fit;
  final double borderRadius;

  @override
  State<StoredReceiptImage> createState() => _StoredReceiptImageState();
}

class _StoredReceiptImageState extends State<StoredReceiptImage> {
  Future<File?>? _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant StoredReceiptImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.relativePath != widget.relativePath) _load();
  }

  void _load() {
    _future = AppScope.read(context).receipts.resolve(widget.relativePath);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.borderRadius),
      child: FutureBuilder<File?>(
        future: _future,
        builder: (context, snapshot) {
          final file = snapshot.data;
          if (file != null) {
            return Image.file(
              file,
              width: widget.width,
              height: widget.height,
              fit: widget.fit,
              errorBuilder: (_, _, _) => _missing(t),
            );
          }
          if (snapshot.connectionState == ConnectionState.done) {
            return _missing(t);
          }
          return Container(
            width: widget.width,
            height: widget.height,
            color: t.canvasAlt,
            alignment: Alignment.center,
            child: const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 1.6),
            ),
          );
        },
      ),
    );
  }

  Widget _missing(AppTokens t) {
    return Container(
      width: widget.width,
      height: widget.height,
      color: t.canvasAlt,
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.image_not_supported_outlined, size: 18, color: t.faint),
          if ((widget.width ?? 0) > 80) ...[
            const SizedBox(height: 4),
            Text(
              'Missing file',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: t.faint,
                    fontSize: 8,
                  ),
            ),
          ],
        ],
      ),
    );
  }
}

class ReceiptGrid extends StatelessWidget {
  const ReceiptGrid({
    super.key,
    required this.paths,
    this.onRemove,
    this.onOpen,
    this.size = 74,
  });

  final List<String> paths;
  final ValueChanged<String>? onRemove;
  final ValueChanged<String>? onOpen;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final path in paths)
          Stack(
            clipBehavior: Clip.none,
            children: [
              Pressable(
                onTap: onOpen == null ? null : () => onOpen!(path),
                borderRadius: 12,
                child: StoredReceiptImage(
                  relativePath: path,
                  width: size,
                  height: size,
                ),
              ),
              if (onRemove != null)
                Positioned(
                  top: -6,
                  right: -6,
                  child: GestureDetector(
                    onTap: () => onRemove!(path),
                    child: Container(
                      width: 21,
                      height: 21,
                      decoration: BoxDecoration(
                        color: AppTokens.of(context).ink,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppTokens.of(context).surface,
                          width: 1.5,
                        ),
                      ),
                      child: Icon(
                        Icons.close_rounded,
                        size: 12,
                        color: AppTokens.of(context).surface,
                      ),
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

Future<void> openReceiptViewer(
  BuildContext context,
  String relativePath,
) async {
  await Navigator.of(context).push(
    PageRouteBuilder(
      opaque: false,
      barrierColor: Colors.black,
      pageBuilder: (_, _, _) => _ReceiptViewer(relativePath: relativePath),
      transitionsBuilder: (_, animation, _, child) =>
          FadeTransition(opacity: animation, child: child),
    ),
  );
}

class _ReceiptViewer extends StatefulWidget {
  const _ReceiptViewer({required this.relativePath});
  final String relativePath;

  @override
  State<_ReceiptViewer> createState() => _ReceiptViewerState();
}

class _ReceiptViewerState extends State<_ReceiptViewer> {
  late final Future<File?> _future =
      AppScope.read(context).receipts.resolve(widget.relativePath);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: FutureBuilder<File?>(
              future: _future,
              builder: (context, snapshot) {
                final file = snapshot.data;
                if (file == null) {
                  return Center(
                    child: snapshot.connectionState == ConnectionState.done
                        ? const Text(
                            'This receipt file is missing.',
                            style: TextStyle(color: Colors.white70),
                          )
                        : const CircularProgressIndicator(color: Colors.white),
                  );
                }
                return InteractiveViewer(
                  minScale: 0.8,
                  maxScale: 5,
                  child: Center(child: Image.file(file)),
                );
              },
            ),
          ),
          Positioned(
            top: MediaQuery.paddingOf(context).top + 8,
            right: 14,
            child: Material(
              color: Colors.white.withValues(alpha: 0.14),
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded, color: Colors.white),
              ),
            ),
          ),
          Positioned(
            left: 18,
            right: 18,
            bottom: MediaQuery.paddingOf(context).bottom + 16,
            child: IgnorePointer(
              child: Text(
                'Pinch to zoom · stored on this device',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: Colors.white54,
                    ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
