import 'dart:ui';

import 'package:flutter/material.dart';

import '../../core/ledger.dart';
import '../../core/money.dart';
import '../../theme/app_theme.dart';
import 'common.dart';

class KpiTrio extends StatelessWidget {
  const KpiTrio({super.key, required this.summary, this.onRemainingTap});

  final LedgerSummary summary;
  final VoidCallback? onRemainingTap;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final valueStyle = textTheme.titleLarge?.copyWith(
      fontFamily: 'InterDisplay',
      fontWeight: FontWeight.w700,
      fontSize: 18,
      letterSpacing: -0.5,
    );
    final values = [
      summary.givenPaise,
      summary.remainingPaise,
      summary.spentPaise,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 7),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'SELECTED TOUR TOTALS',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelSmall?.copyWith(
                    color: t.muted,
                    fontSize: 9.5,
                    letterSpacing: 0.8,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Full-tour balance',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: textTheme.labelSmall?.copyWith(
                    color: t.faint,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            const gap = 10.0;
            final width = (constraints.maxWidth - gap * 2) / 3;
            final textScale = MediaQuery.textScalerOf(context).scale(1.0);
            final fits =
                width >= 96 &&
                textScale <= 1.35 &&
                values.every(
                  (value) => _fits(
                    formatPaise(value),
                    valueStyle ?? const TextStyle(fontSize: 18),
                    width - 24,
                  ),
                );
            final cards = [
              _KpiCard(
                label: 'Given Amount',
                value: summary.givenPaise,
                support: 'Total advances',
                icon: Icons.account_balance_wallet_rounded,
                tone: t.ink,
                iconTint: t.primary,
                background: t.glassFill,
                border: t.glassBorder,
                valueStyle: valueStyle,
                compact: fits,
              ),
              _KpiCard(
                label: 'Remaining Amount',
                value: summary.remainingPaise,
                support: summary.remainingPaise < 0
                    ? 'Extra spent: ${formatPaise(summary.remainingPaise.abs())}'
                    : summary.remainingPaise == 0
                    ? 'Exact zero balance'
                    : 'Available balance',
                icon: summary.remainingPaise < 0
                    ? Icons.trending_down_rounded
                    : Icons.savings_rounded,
                tone: summary.remainingPaise < 0
                    ? Colors.white
                    : summary.remainingPaise == 0
                    ? t.mint
                    : Colors.white,
                iconTint: summary.remainingPaise == 0 ? t.mint : Colors.white,
                background: summary.remainingPaise == 0 ? t.mintSoft : null,
                border: summary.remainingPaise == 0
                    ? t.mint.withValues(alpha: 0.3)
                    : Colors.white.withValues(alpha: 0.25),
                gradient: summary.remainingPaise < 0
                    ? const LinearGradient(
                        colors: [Color(0xFFD93F33), Color(0xFFB42318)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      )
                    : summary.remainingPaise > 0
                    ? LinearGradient(
                        colors: [t.primary, t.primaryDeep],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      )
                    : null,
                valueStyle: valueStyle,
                compact: fits,
                onTap: onRemainingTap,
                highlight: true,
              ),
              _KpiCard(
                label: 'Spent Amount',
                value: summary.spentPaise,
                support: summary.refundsPaise > 0
                    ? 'After refunds'
                    : 'Gross expenses',
                icon: Icons.receipt_long_rounded,
                tone: t.ink,
                iconTint: t.primary,
                background: t.glassFill,
                border: t.glassBorder,
                valueStyle: valueStyle,
                compact: fits,
              ),
            ];

            if (fits) {
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: cards[0]),
                    const SizedBox(width: gap),
                    Expanded(child: cards[1]),
                    const SizedBox(width: gap),
                    Expanded(child: cards[2]),
                  ],
                ),
              );
            }
            return Column(
              children: [
                cards[0],
                const SizedBox(height: gap),
                cards[1],
                const SizedBox(height: gap),
                cards[2],
              ],
            );
          },
        ),
      ],
    );
  }

  bool _fits(String value, TextStyle style, double width) {
    final painter = TextPainter(
      text: TextSpan(text: value, style: style),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    final fit = painter.width <= width;
    painter.dispose();
    return fit;
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.label,
    required this.value,
    required this.support,
    required this.icon,
    required this.tone,
    required this.iconTint,
    required this.background,
    required this.border,
    required this.valueStyle,
    required this.compact,
    this.gradient,
    this.onTap,
    this.highlight = false,
  });

  final String label;
  final int value;
  final String support;
  final IconData icon;
  final Color tone;
  final Color iconTint;
  final Color? background;
  final Color? border;
  final Gradient? gradient;
  final TextStyle? valueStyle;
  final bool compact;
  final VoidCallback? onTap;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final soft = iconTint.withValues(alpha: highlight ? 0.18 : (t.isDark ? 0.16 : 0.11));
    final box = AnimatedContainer(
      duration: AppMotion.medium,
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.all(compact ? 11 : 16),
      decoration: BoxDecoration(
        color: gradient == null ? (background ?? t.glassFill) : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: border ?? t.glassBorder,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: (gradient is LinearGradient
                    ? (gradient! as LinearGradient).colors.first
                    : (t.isDark ? Colors.black : const Color(0xFF1766C2)))
                .withValues(alpha: gradient != null ? 0.25 : (t.isDark ? 0.22 : 0.06)),
            blurRadius: gradient != null ? 24 : 16,
            offset: Offset(0, gradient != null ? 10 : 5),
          ),
        ],
      ),
      child: compact
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: gradient != null
                            ? Colors.white.withValues(alpha: 0.2)
                            : soft,
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: Icon(
                        icon,
                        size: 12,
                        color: gradient != null ? Colors.white : iconTint,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          label,
                          maxLines: 1,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: tone.withValues(alpha: 0.86),
                                fontSize: 9.5,
                                letterSpacing: 0.1,
                              ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 9),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: AmountText(
                    paise: value,
                    animate: true,
                    style: valueStyle?.copyWith(color: tone),
                    semanticLabel: '$label ${formatPaise(value)}',
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  support,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: tone.withValues(alpha: 0.78),
                    fontWeight: FontWeight.w500,
                    fontSize: 9,
                  ),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: gradient != null
                            ? Colors.white.withValues(alpha: 0.2)
                            : soft,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(
                        icon,
                        size: 20,
                        color: gradient != null ? Colors.white : iconTint,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            label,
                            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              color: tone.withValues(alpha: 0.84),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            support,
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: tone.withValues(alpha: 0.72),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: AmountText(
                    paise: value,
                    animate: true,
                    style: valueStyle?.copyWith(color: tone, fontSize: 22),
                  ),
                ),
              ],
            ),
    );
    final content = ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: box,
      ),
    );

    final accessible = Semantics(
      container: true,
      label: '$label, ${formatPaise(value)}. $support',
      child: ExcludeSemantics(child: content),
    );
    if (onTap == null) return accessible;
    return Pressable(onTap: onTap, borderRadius: 20, child: accessible);
  }
}

class SettlementCard extends StatelessWidget {
  const SettlementCard({
    super.key,
    required this.summary,
    this.onAction,
    this.actionLabel,
  });

  final LedgerSummary summary;
  final VoidCallback? onAction;
  final String? actionLabel;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final negative = summary.remainingPaise < 0;
    final zero = summary.remainingPaise == 0;
    final tone = negative ? t.coral : (zero ? t.mint : t.amber);
    final soft = negative ? t.coralSoft : (zero ? t.mintSoft : t.amberSoft);
    return SoftCard(
      color: soft,
      borderColor: tone.withValues(alpha: 0.18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: tone.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              negative
                  ? Icons.assignment_return_outlined
                  : (zero ? Icons.check_circle_outline_rounded : Icons.savings_outlined),
              color: tone,
              size: 22,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  summary.settlementTitle,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: tone,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  summary.settlementDetail,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: t.muted,
                  ),
                ),
                if (onAction != null && actionLabel != null) ...[
                  const SizedBox(height: 5),
                  GestureDetector(
                    onTap: onAction,
                    child: Text(
                      actionLabel!,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: tone,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          AmountText(
            paise: summary.remainingPaise,
            plus: true,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: tone,
              fontFamily: 'InterDisplay',
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
