import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app_scope.dart';
import '../../core/money.dart';
import '../../theme/app_theme.dart';

class Ins {
  const Ins._();
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 20.0;
  static const xxl = 24.0;
  static const xxxl = 32.0;
  static const huge = 40.0;
}

class Rad {
  const Rad._();
  static const sm = 10.0;
  static const md = 14.0;
  static const lg = 18.0;
  static const xl = 24.0;
  static const xxl = 28.0;
}

class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: t.isDark
                  ? const [Color(0xFF060B14), Color(0xFF0A1628), Color(0xFF0E1D33)]
                  : [t.canvas, const Color(0xFFFAFDFF), Colors.white],
              stops: const [0, 0.45, 1],
            ),
          ),
        ),
        Positioned(
          top: -150,
          right: -120,
          child: IgnorePointer(
            child: Container(
              width: 390,
              height: 390,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    t.primary.withValues(alpha: t.isDark ? 0.22 : 0.19),
                    t.primary.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          top: 210,
          left: -150,
          child: IgnorePointer(
            child: Container(
              width: 340,
              height: 340,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    const Color(0xFF66B9FF).withValues(alpha: t.isDark ? 0.14 : 0.17),
                    const Color(0xFF66B9FF).withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          bottom: -190,
          right: -110,
          child: IgnorePointer(
            child: Container(
              width: 410,
              height: 410,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    t.mint.withValues(alpha: t.isDark ? 0.12 : 0.11),
                    t.mint.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.scale = 0.975,
    this.borderRadius = Rad.xl,
    this.haptic = true,
    this.semanticsLabel,
    this.enabled = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double scale;
  final double borderRadius;
  final bool haptic;
  final String? semanticsLabel;
  final bool enabled;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _pressed = false;

  void _down(TapDownDetails _) {
    if (!widget.enabled || widget.onTap == null) return;
    setState(() => _pressed = true);
  }

  void _up(TapUpDetails _) {
    if (!_pressed) return;
    setState(() => _pressed = false);
  }

  void _cancel() {
    if (!_pressed) return;
    setState(() => _pressed = false);
  }

  void _tap() {
    if (!widget.enabled) return;
    if (widget.haptic) {
      final controller = AppScope.readOrNull(context);
      if (controller?.settings.haptics ?? true) {
        HapticFeedback.selectionClick();
      }
    }
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        AppMotion.reduceMotion(context) ||
        (AppScope.maybeOf(context)?.settings.reduceMotion ?? false);
    final child = Semantics(
      button: widget.onTap != null,
      label: widget.semanticsLabel,
      enabled: widget.enabled,
      child: AnimatedScale(
        scale: _pressed && !reduceMotion ? widget.scale : 1,
        duration: AppMotion.fast,
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
    if (widget.onTap == null && widget.onLongPress == null) return child;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: _down,
      onTapUp: _up,
      onTapCancel: _cancel,
      onTap: _tap,
      onLongPress: widget.onLongPress,
      child: child,
    );
  }
}

class SoftCard extends StatelessWidget {
  const SoftCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(Ins.xl),
    this.onTap,
    this.color,
    this.gradient,
    this.borderColor,
    this.radius = Rad.xl,
    this.elevated = false,
    this.frosted = true,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;
  final Gradient? gradient;
  final Color? borderColor;
  final double radius;
  final bool elevated;
  final bool frosted;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final effectiveGradient = gradient ??
        (color == null && frosted
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: t.isDark
                    ? [
                        const Color(0xFF15253B).withValues(alpha: 0.78),
                        const Color(0xFF0F1B2C).withValues(alpha: 0.68),
                      ]
                    : [
                        Colors.white.withValues(alpha: 0.86),
                        const Color(0xFFF3F8FF).withValues(alpha: 0.74),
                      ],
              )
            : null);
    final effectiveColor = effectiveGradient == null ? (color ?? t.glassFill) : null;
    final box = AnimatedContainer(
      duration: AppMotion.medium,
      curve: Curves.easeOutCubic,
      padding: padding,
      decoration: BoxDecoration(
        color: effectiveColor,
        gradient: effectiveGradient,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: borderColor ?? (frosted ? t.glassBorder : t.border),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: (t.isDark ? Colors.black : const Color(0xFF1766C2))
                .withValues(alpha: elevated ? (t.isDark ? 0.34 : 0.09) : (t.isDark ? 0.22 : 0.045)),
            blurRadius: elevated ? 28 : 18,
            offset: Offset(0, elevated ? 12 : 6),
          ),
        ],
      ),
      child: child,
    );
    final content = frosted
        ? ClipRRect(
            borderRadius: BorderRadius.circular(radius),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: box,
            ),
          )
        : box;
    if (onTap == null) return content;
    return Pressable(
      onTap: onTap,
      borderRadius: radius,
      child: content,
    );
  }
}

class BlueIconTile extends StatelessWidget {
  const BlueIconTile({
    super.key,
    required this.icon,
    this.size = 40,
    this.prominent = false,
    this.color,
  });

  final IconData icon;
  final double size;
  final bool prominent;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final base = color ?? t.primary;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: prominent
            ? LinearGradient(
                colors: [base, color == null ? t.primaryDeep : base.withValues(alpha: 0.8)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        color: prominent
            ? null
            : (color != null
                ? color!.withValues(alpha: t.isDark ? 0.18 : 0.12)
                : t.canvasAlt),
        borderRadius: BorderRadius.circular(size * 0.32),
        border: Border.all(
          color: prominent
              ? Colors.white.withValues(alpha: 0.24)
              : base.withValues(alpha: 0.16),
        ),
        boxShadow: prominent
            ? [
                BoxShadow(
                  color: base.withValues(alpha: 0.26),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ]
            : null,
      ),
      child: Icon(
        icon,
        size: size * 0.5,
        color: prominent ? Colors.white : base,
      ),
    );
  }
}

class SectionHeading extends StatelessWidget {
  const SectionHeading({
    super.key,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
    this.padding = EdgeInsets.zero,
  });

  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleMedium),
                if (subtitle != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    subtitle!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: t.muted,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (actionLabel != null && onAction != null)
            TextButton(
              onPressed: onAction,
              child: Text(actionLabel!),
            ),
        ],
      ),
    );
  }
}

class AppIconButton extends StatelessWidget {
  const AppIconButton({
    super.key,
    required this.icon,
    this.onPressed,
    this.tooltip,
    this.size = 44,
    this.filled = false,
    this.badge,
  });

  final Widget icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final double size;
  final bool filled;
  final Widget? badge;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final radius = size * 0.34;
    final button = ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Material(
          color: filled ? t.glassFillStrong : t.glassFill,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radius),
            side: BorderSide(color: t.glassBorder),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: SizedBox(
              width: size,
              height: size,
              child: Center(child: icon),
            ),
          ),
        ),
      ),
    );
    final wrapped = badge == null
        ? button
        : Stack(clipBehavior: Clip.none, children: [button, badge!]);
    if (tooltip == null) return wrapped;
    return Tooltip(message: tooltip!, child: wrapped);
  }
}

class PageHeader extends StatelessWidget {
  const PageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.leading,
    this.showBack = true,
    this.padding = const EdgeInsets.fromLTRB(Ins.lg, Ins.sm, Ins.lg, Ins.md),
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget? leading;
  final bool showBack;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Padding(
      padding: padding,
      child: Row(
        children: [
          if (leading != null)
            leading!
          else if (showBack)
            AppIconButton(
              icon: const Icon(Icons.arrow_back_rounded, size: 20),
              tooltip: 'Back',
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          if (showBack || leading != null) const SizedBox(width: Ins.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: t.muted,
                    ),
                  ),
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: Ins.sm),
            trailing!,
          ],
        ],
      ),
    );
  }
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.loading = false,
    this.expand = true,
    this.variant = ButtonVariant.primary,
    this.compact = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final bool expand;
  final ButtonVariant variant;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final enabled = onPressed != null && !loading;
    final (gradient, foreground, border) = switch (variant) {
      ButtonVariant.primary => (
        LinearGradient(
          colors: enabled
              ? [t.primary, t.primaryDeep]
              : [t.faint.withValues(alpha: 0.5), t.faint.withValues(alpha: 0.35)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        Colors.white,
        Colors.white.withValues(alpha: enabled ? 0.25 : 0.0),
      ),
      ButtonVariant.danger => (
        const LinearGradient(colors: [Color(0xFFD6453B), Color(0xFFB42318)]),
        Colors.white,
        Colors.white.withValues(alpha: 0.2),
      ),
      ButtonVariant.tonal => (
        LinearGradient(
          colors: [t.glassTint, t.glassFill],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        t.ink,
        t.glassBorder,
      ),
    };
    final content = AnimatedContainer(
      duration: AppMotion.fast,
      height: compact ? 46 : 56,
      padding: EdgeInsets.symmetric(horizontal: compact ? 16 : 20),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
        boxShadow: enabled && variant == ButtonVariant.primary
            ? [
                BoxShadow(
                  color: t.primary.withValues(alpha: t.isDark ? 0.22 : 0.24),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ]
            : null,
      ),
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (loading)
            SizedBox(
              width: 17,
              height: 17,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: foreground,
              ),
            )
          else if (icon != null)
            Icon(icon, size: compact ? 18 : 20, color: foreground),
          if (loading || icon != null) const SizedBox(width: 9),
          Flexible(
            child: Text(
              loading ? 'Working…' : label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: foreground,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
    final button = Pressable(
      onTap: enabled ? onPressed : null,
      borderRadius: 16,
      enabled: enabled,
      child: content,
    );
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}

enum ButtonVariant { primary, tonal, danger }

class GhostButton extends StatelessWidget {
  const GhostButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.danger = false,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final color = danger ? t.coral : t.primary;
    return TextButton.icon(
      onPressed: onPressed,
      icon: icon == null ? const SizedBox.shrink() : Icon(icon, size: 18),
      label: Text(label),
      style: TextButton.styleFrom(
        foregroundColor: color,
        textStyle: Theme.of(context).textTheme.labelLarge,
      ),
    );
  }
}

class ModernSwitch extends StatelessWidget {
  const ModernSwitch({super.key, required this.value, required this.onChanged});
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Material(
      type: MaterialType.transparency,
      child: Switch(
        value: value,
        onChanged: onChanged,
        thumbColor: const WidgetStatePropertyAll(Colors.white),
        trackColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected) ? t.primary : t.canvasAlt;
        }),
        trackOutlineColor: WidgetStatePropertyAll(t.border),
      ),
    );
  }
}

class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    this.color,
    this.icon,
    this.compact = false,
  });

  final String label;
  final Color? color;
  final IconData? icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final tone = color ?? t.primary;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: t.isDark ? 0.18 : 0.11),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: compact ? 11 : 13, color: tone),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: tone,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );
  }
}

class AmountText extends StatelessWidget {
  const AmountText({
    super.key,
    required this.paise,
    this.style,
    this.color,
    this.plus = false,
    this.animate = false,
    this.duration = const Duration(milliseconds: 750),
    this.semanticLabel,
  });

  final int paise;
  final TextStyle? style;
  final Color? color;
  final bool plus;
  final bool animate;
  final Duration duration;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final effectiveStyle = (style ?? Theme.of(context).textTheme.titleLarge)
        ?.copyWith(
          color: color ?? style?.color,
          fontFeatures: const [FontFeature.tabularFigures()],
        );
    if (!animate || AppMotion.reduceMotion(context)) {
      return _text(formatPaise(paise, plus: plus), effectiveStyle);
    }
    return TweenAnimationBuilder<int>(
      tween: IntTween(begin: 0, end: paise),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, value, _) =>
          _text(formatPaise(value, plus: plus), effectiveStyle),
    );
  }

  Widget _text(String value, TextStyle? style) {
    return Semantics(
      label: semanticLabel ?? value,
      child: ExcludeSemantics(
        child: Text(value, style: style),
      ),
    );
  }
}

class AnimatedBar extends StatelessWidget {
  const AnimatedBar({
    super.key,
    required this.value,
    this.color,
    this.trackColor,
    this.height = 8,
    this.radius = 8,
  });

  final double value;
  final Color? color;
  final Color? trackColor;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final safe = value.isFinite ? value.clamp(0.0, 1.0) : 0.0;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: trackColor ?? t.canvasAlt),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: safe),
              duration: AppMotion.reduceMotion(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) => Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: value,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          color ?? t.primary,
                          (color ?? t.primary).withValues(alpha: 0.65),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(radius),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class Reveal extends StatefulWidget {
  const Reveal({
    super.key,
    required this.child,
    this.index = 0,
    this.offset = 0.035,
    this.duration = const Duration(milliseconds: 560),
  });

  final Widget child;
  final int index;
  final double offset;
  final Duration duration;

  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _timer;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final settingsMotion = AppScope.maybeOf(context)?.settings.reduceMotion ?? false;
    if (AppMotion.reduceMotion(context) || settingsMotion) {
      _controller.value = 1;
      return;
    }
    _timer = Timer(Duration(milliseconds: 40 + widget.index * 60), () {
      if (!mounted) return;
      _controller.forward();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: Offset(0, widget.offset),
          end: Offset.zero,
        ).animate(curved),
        child: widget.child,
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.primaryLabel,
    this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? primaryLabel;
  final VoidCallback? onPrimary;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Ins.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    t.primary.withValues(alpha: 0.2),
                    t.primary.withValues(alpha: 0.04),
                  ],
                ),
                border: Border.all(color: t.border),
              ),
              child: Icon(icon, size: 36, color: t.primary),
            ),
            const SizedBox(height: Ins.xl),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: Ins.sm),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: t.muted,
              ),
            ),
            if (primaryLabel != null && onPrimary != null) ...[
              const SizedBox(height: Ins.xl),
              PrimaryButton(
                label: primaryLabel!,
                onPressed: onPrimary,
                expand: false,
              ),
            ],
            if (secondaryLabel != null && onSecondary != null) ...[
              const SizedBox(height: Ins.xs),
              GhostButton(label: secondaryLabel!, onPressed: onSecondary),
            ],
          ],
        ),
      ),
    );
  }
}

class SheetHandle extends StatelessWidget {
  const SheetHandle({super.key});
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 38,
        height: 4,
        margin: const EdgeInsets.only(top: 10, bottom: 4),
        decoration: BoxDecoration(
          color: AppTokens.of(context).border,
          borderRadius: BorderRadius.circular(4),
        ),
      ),
    );
  }
}

class SheetTitle extends StatelessWidget {
  const SheetTitle({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(Ins.xl, Ins.sm, Ins.lg, Ins.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.headlineSmall),
                if (subtitle != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    subtitle!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: t.muted,
                    ),
                  ),
                ],
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class FieldLabel extends StatelessWidget {
  const FieldLabel(this.label, {super.key, this.optional = false});
  final String label;
  final bool optional;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 7, left: 2),
      child: Row(
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: t.muted,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (optional) ...[
            const SizedBox(width: 5),
            Text(
              'Optional',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: t.faint,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class InfoRow extends StatelessWidget {
  const InfoRow({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.valueColor,
    this.dense = false,
  });

  final String label;
  final String value;
  final IconData? icon;
  final Color? valueColor;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Padding(
      padding: EdgeInsets.symmetric(vertical: dense ? 6 : 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 17, color: t.faint),
            const SizedBox(width: 9),
          ],
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: t.muted,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: valueColor ?? t.ink,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class Dot extends StatelessWidget {
  const Dot({super.key, required this.color, this.size = 7});
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class SoftDivider extends StatelessWidget {
  const SoftDivider({super.key, this.vertical = 16});
  final double vertical;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: vertical),
      child: Divider(color: AppTokens.of(context).border, height: 1),
    );
  }
}

Future<T?> showAppSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool dismissible = true,
  bool useSafeArea = true,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: useSafeArea,
    isDismissible: dismissible,
    enableDrag: dismissible,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.38),
    builder: (sheetContext) {
      final t = AppTokens.of(sheetContext);
      return Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(Rad.xxl),
          ),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: t.isDark
                      ? [
                          const Color(0xFF132237).withValues(alpha: 0.92),
                          const Color(0xFF0C1626).withValues(alpha: 0.95),
                        ]
                      : [
                          Colors.white.withValues(alpha: 0.92),
                          const Color(0xFFF5FAFF).withValues(alpha: 0.95),
                        ],
                ),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(Rad.xxl),
                ),
                border: Border(
                  top: BorderSide(color: t.glassBorder, width: 1.2),
                ),
              ),
              child: builder(sheetContext),
            ),
          ),
        ),
      );
    },
  );
}

void showAppSnack(
  BuildContext context,
  String message, {
  String? actionLabel,
  VoidCallback? onAction,
  bool error = false,
}) {
  final t = AppTokens.of(context);
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        backgroundColor: error ? t.coral : t.snackBackground,
        content: Row(
          children: [
            Icon(
              error ? Icons.error_outline_rounded : Icons.check_circle_rounded,
              color: Colors.white,
              size: 19,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
        action: actionLabel != null && onAction != null
            ? SnackBarAction(
                label: actionLabel,
                onPressed: onAction,
                textColor: Colors.white,
              )
            : null,
      ),
    );
}

Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Confirm',
  String cancelLabel = 'Cancel',
  IconData icon = Icons.help_outline_rounded,
  bool destructive = false,
  Widget? extra,
}) async {
  final t = AppTokens.of(context);
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      icon: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: (destructive ? t.coral : t.primary).withValues(alpha: 0.1),
        ),
        child: Icon(
          icon,
          color: destructive ? t.coral : t.primary,
          size: 26,
        ),
      ),
      title: Text(title, textAlign: TextAlign.center),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(dialogContext).textTheme.bodyMedium?.copyWith(
              color: t.muted,
            ),
          ),
          if (extra != null) ...[
            const SizedBox(height: Ins.lg),
            extra,
          ],
        ],
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(cancelLabel),
        ),
        FilledButton(
          style: destructive
              ? FilledButton.styleFrom(
                  backgroundColor: t.coral,
                  foregroundColor: Colors.white,
                )
              : null,
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}

Future<bool> showTypedConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String expected,
  String confirmLabel = 'Delete everything',
}) async {
  final t = AppTokens.of(context);
  final controller = TextEditingController();
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (context, setState) {
          final matches = controller.text.trim() == expected;
          return AlertDialog(
            icon: Icon(Icons.warning_amber_rounded, color: t.coral, size: 30),
            title: Text(title, textAlign: TextAlign.center),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: t.muted,
                  ),
                ),
                const SizedBox(height: Ins.lg),
                TextField(
                  controller: controller,
                  autofocus: true,
                  textCapitalization: TextCapitalization.characters,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: 'Type $expected to confirm',
                  ),
                ),
              ],
            ),
            actionsAlignment: MainAxisAlignment.center,
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: t.coral),
                onPressed: matches
                    ? () => Navigator.of(dialogContext).pop(true)
                    : null,
                child: Text(confirmLabel),
              ),
            ],
          );
        },
      );
    },
  );
  controller.dispose();
  return result ?? false;
}

void hapticTap(BuildContext context) {
  if (AppScope.read(context).settings.haptics) {
    HapticFeedback.selectionClick();
  }
}
