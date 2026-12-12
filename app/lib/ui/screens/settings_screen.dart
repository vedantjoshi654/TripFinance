import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../app_scope.dart';
import '../../core/dates.dart';
import '../../models.dart';
import '../../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/receipt_bits.dart';
import 'backup_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final t = AppTokens.of(context);
    final profile = controller.profile;
    final settings = controller.settings;
    final backupLabel = settings.lastBackupAt == null
        ? 'No backup yet'
        : 'Last backup ${formatDateTime(settings.lastBackupAt!)}';

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 118),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Settings',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          letterSpacing: -0.9,
                        ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Your workspace, preferences and data',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: t.muted,
                        ),
                  ),
                ],
              ),
            ),
            AppIconButton(
              icon: const Icon(Icons.shield_outlined, size: 20),
              tooltip: 'Backup & restore',
              onPressed: () => openBackupScreen(context),
            ),
          ],
        ),
        const SizedBox(height: 18),
        _ProfileHero(
          profile: profile,
          onEdit: () => openProfileEditor(context),
        ),
        const SizedBox(height: 22),
        const SectionHeading(
          title: 'Expense defaults',
          subtitle: 'What new entries start with',
        ),
        const SizedBox(height: 10),
        SoftCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              _SettingsTile(
                icon: Icons.account_balance_wallet_outlined,
                title: 'Default payment method',
                subtitle: settings.defaultPaymentMethod.label,
                onTap: () => _choosePaymentMethod(context),
              ),
              const _GroupDivider(),
              _SettingsTile(
                icon: Icons.attachment_rounded,
                title: 'Include receipts in PDFs',
                subtitle: 'The composer can still override this',
                trailing: ModernSwitch(
                  value: settings.includeReceiptsByDefault,
                  onChanged: (value) => controller.updateSettings(
                    (settings) => settings.includeReceiptsByDefault = value,
                  ),
                ),
              ),
              const _GroupDivider(),
              _SettingsTile(
                icon: Icons.bolt_outlined,
                title: 'Quick-add shortcuts',
                subtitle: settings.favoriteCategories
                    .map((code) => ExpenseCategory.fromCode(code).label)
                    .take(3)
                    .join(' · '),
                onTap: () => _chooseFavorites(context),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        const SectionHeading(
          title: 'Appearance & feel',
          subtitle: 'The app follows your choice instantly',
        ),
        const SizedBox(height: 10),
        SoftCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FieldLabel('Theme'),
              Row(
                children: [
                  _ThemeChoice(
                    label: 'System',
                    icon: Icons.brightness_auto_outlined,
                    selected: settings.themeMode == 'system',
                    onTap: () => controller.updateSettings(
                      (settings) => settings.themeMode = 'system',
                    ),
                  ),
                  const SizedBox(width: 8),
                  _ThemeChoice(
                    label: 'Light',
                    icon: Icons.light_mode_outlined,
                    selected: settings.themeMode == 'light',
                    onTap: () => controller.updateSettings(
                      (settings) => settings.themeMode = 'light',
                    ),
                  ),
                  const SizedBox(width: 8),
                  _ThemeChoice(
                    label: 'Dark',
                    icon: Icons.dark_mode_outlined,
                    selected: settings.themeMode == 'dark',
                    onTap: () => controller.updateSettings(
                      (settings) => settings.themeMode = 'dark',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _InlineSwitch(
                title: 'Reduce motion',
                subtitle: 'Shortens decorative transitions',
                value: settings.reduceMotion,
                onChanged: (value) => controller.updateSettings(
                  (settings) => settings.reduceMotion = value,
                ),
              ),
              const SizedBox(height: 8),
              _InlineSwitch(
                title: 'Haptic feedback',
                subtitle: 'A small tap when actions complete',
                value: settings.haptics,
                onChanged: (value) => controller.updateSettings(
                  (settings) => settings.haptics = value,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        const SectionHeading(
          title: 'Data & storage',
          subtitle: 'Everything lives on this device',
        ),
        const SizedBox(height: 10),
        SoftCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              _SettingsTile(
                icon: Icons.cloud_off_outlined,
                title: 'Backup & restore',
                subtitle: backupLabel,
                trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                onTap: () => openBackupScreen(context),
              ),
              const _GroupDivider(),
              _SettingsTile(
                icon: Icons.storage_outlined,
                title: 'Storage used',
                subtitle:
                    '${_bytesLabel(controller.storageStats['receiptsBytes'])} receipts · '
                    '${_bytesLabel(controller.storageStats['reportsBytes'])} reports',
                trailing: AppIconButton(
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  tooltip: 'Refresh storage',
                  size: 34,
                  onPressed: () async {
                    await controller.refreshStats();
                    if (context.mounted) {
                      showAppSnack(context, 'Storage usage refreshed.');
                    }
                  },
                ),
              ),
              const _GroupDivider(),
              _SettingsTile(
                icon: Icons.auto_awesome_outlined,
                title: 'Load the sample tour',
                subtitle: 'A three-day fixture you can explore safely',
                onTap: () => _loadSample(context),
              ),
              const _GroupDivider(),
              _SettingsTile(
                icon: Icons.delete_sweep_outlined,
                title: 'Clear all local data',
                subtitle: 'Removes tours, receipts, reports and backups',
                destructive: true,
                onTap: () => _clearData(context),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        const SectionHeading(
          title: 'About',
          subtitle: 'How this app works — and what it does not do',
        ),
        const SizedBox(height: 10),
        SoftCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              _SettingsTile(
                icon: Icons.calculate_outlined,
                title: 'How the totals work',
                subtitle: 'Given · Spent · Remaining, in integer paise',
                onTap: () => _showLedgerExplanation(context),
              ),
              const _GroupDivider(),
              _SettingsTile(
                icon: Icons.info_outline_rounded,
                title: 'Limitations & privacy',
                subtitle: 'Offline, single-employee, INR only',
                onTap: () => _showLimitations(context),
              ),
              const _GroupDivider(),
              _SettingsTile(
                icon: Icons.flight_takeoff_rounded,
                title: 'Tour Expense Tracker',
                subtitle: 'Version ${controller.appVersion} · fully offline',
                trailing: StatusPill(
                  label: 'LOCAL',
                  color: t.mint,
                  icon: Icons.lock_outline_rounded,
                  compact: true,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Center(
          child: Text(
            'Built for field teams who need clear answers, not loose change.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: t.faint,
                  fontSize: 9,
                ),
          ),
        ),
      ],
    );
  }

  Future<void> _choosePaymentMethod(BuildContext context) async {
    final controller = AppScope.read(context);
    final selected = await showAppSheet<PaymentMethod>(
      context,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SheetHandle(),
            const SheetTitle(
              title: 'Default payment method',
              subtitle: 'New expenses start with this method.',
            ),
            for (final method in PaymentMethod.values)
              ListTile(
                leading: Icon(
                  _paymentIcon(method),
                  color: method == controller.settings.defaultPaymentMethod
                      ? AppTokens.of(sheetContext).primary
                      : null,
                ),
                title: Text(method.label),
                trailing: method == controller.settings.defaultPaymentMethod
                    ? const Icon(Icons.check_circle_rounded, size: 20)
                    : null,
                onTap: () => Navigator.of(sheetContext).pop(method),
              ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
    if (selected == null || !context.mounted) return;
    await controller.updateSettings(
      (settings) => settings.defaultPaymentMethod = selected,
    );
    if (context.mounted) {
      showAppSnack(context, 'Default payment method set to ${selected.label}.');
    }
  }

  Future<void> _chooseFavorites(BuildContext context) async {
    final controller = AppScope.read(context);
    final initial = controller.settings.favoriteCategories
        .map(ExpenseCategory.fromCode)
        .toSet();
    final result = await showAppSheet<List<String>>(
      context,
      builder: (sheetContext) => _FavoriteCategorySheet(initial: initial),
    );
    if (result == null || !context.mounted) return;
    await controller.updateSettings(
      (settings) => settings.favoriteCategories = result,
    );
    if (context.mounted) {
      showAppSnack(context, 'Quick-add shortcuts updated.');
    }
  }

  Future<void> _loadSample(BuildContext context) async {
    final controller = AppScope.read(context);
    final confirmed = await showConfirmDialog(
      context,
      title: 'Load the sample tour?',
      message:
          'This adds a three-day Pune tour with the acceptance fixture: ₹5,000 + ₹1,000 advances, ₹6,400 gross expenses and a ₹100 refund. Your existing data stays untouched.',
      confirmLabel: 'Add sample tour',
      icon: Icons.auto_awesome_outlined,
    );
    if (!confirmed || !context.mounted) return;
    try {
      final tour = await controller.loadSampleTour();
      if (!context.mounted) return;
      showAppSnack(context, '“${tour.primaryLabel}” is ready.');
    } catch (error) {
      if (context.mounted) showAppSnack(context, '$error', error: true);
    }
  }

  Future<void> _clearData(BuildContext context) async {
    final controller = AppScope.read(context);
    final confirmed = await showTypedConfirmDialog(
      context,
      title: 'Erase everything?',
      message:
          'This permanently removes every tour, expense, receipt, report and backup on this device. It cannot be undone without a backup file.',
      expected: 'DELETE',
    );
    if (!confirmed || !context.mounted) return;
    try {
      await controller.clearAllData();
      if (!context.mounted) return;
      showAppSnack(context, 'All local data has been cleared.');
    } catch (error) {
      if (context.mounted) showAppSnack(context, '$error', error: true);
    }
  }

  void _showLedgerExplanation(BuildContext context) {
    final t = AppTokens.of(context);
    showAppSheet(
      context,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.82,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SheetHandle(),
              const SheetTitle(
                title: 'How the totals work',
                subtitle: 'One shared calculation layer, used everywhere.',
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
                  children: [
                    _FormulaRow(
                      label: 'Given',
                      formula: 'Opening advance + advances in period',
                      note: 'What the company has placed with you.',
                    ),
                    const SizedBox(height: 12),
                    _FormulaRow(
                      label: 'Spent',
                      formula: 'Gross expenses − linked refunds',
                      note: 'A refund reduces the spend it belongs to.',
                    ),
                    const SizedBox(height: 12),
                    _FormulaRow(
                      label: 'Remaining',
                      formula: 'Given − Spent',
                      note:
                          'Positive means an advance balance to return. Negative means excess expenses to claim.',
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: t.mintSoft,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.verified_outlined, size: 18, color: t.mint),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              'Every amount is stored as integer paise. Totals add and subtract whole paise only, so no floating-point rounding can move a rupee.',
                              style: Theme.of(sheetContext)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: t.ink, height: 1.5),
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

  void _showLimitations(BuildContext context) {
    final t = AppTokens.of(context);
    const items = [
      (
        'Local-only by design',
        'There is no account, cloud sync or server. Uninstalling the app removes local data unless you exported a backup.',
      ),
      (
        'Single employee profile',
        'One person and one workspace per install. Multiple employees need separate devices or profiles.',
      ),
      (
        'Receipts are images, not OCR',
        'The app stores and prints attached photos. It does not read amounts or bill numbers automatically.',
      ),
      (
        'No approval workflow',
        'Settlement labels are descriptive. They never claim that a company approved, paid or reimbursed anything.',
      ),
      (
        'Indian rupees only',
        'Amounts and reports use INR with Indian digit grouping. Multi-currency is not supported.',
      ),
      (
        'Backups are not encrypted',
        'A backup ZIP contains your data and receipt images. Store and share it carefully.',
      ),
    ];
    showAppSheet(
      context,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.85,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SheetHandle(),
              const SheetTitle(
                title: 'Honest limitations',
                subtitle: 'Clarity beats hidden assumptions.',
              ),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: t.primary.withValues(alpha: 0.09),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.check_rounded,
                            size: 14,
                            color: t.primary,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.$1,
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
                                item.$2,
                                style: Theme.of(sheetContext)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: t.muted,
                                      height: 1.5,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileHero extends StatelessWidget {
  const _ProfileHero({required this.profile, required this.onEdit});

  final Profile profile;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final complete = profile.isExportReady;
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
            blurRadius: 30,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              _Avatar(profile: profile),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.employeeName.trim().isEmpty
                          ? 'Add your profile'
                          : profile.employeeName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        if (profile.designation.trim().isNotEmpty)
                          profile.designation,
                        if (profile.employeeCode.trim().isNotEmpty)
                          profile.employeeCode,
                      ].join(' · ').ifEmpty(
                            'Used on statements and settlement reports',
                          ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: Colors.white.withValues(alpha: 0.58),
                          ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(
                          complete
                              ? Icons.verified_rounded
                              : Icons.info_outline_rounded,
                          size: 12,
                          color: complete
                              ? const Color(0xFF7FF0CB)
                              : const Color(0xFFFFD48A),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          complete
                              ? 'Statement-ready profile'
                              : 'Name and company make PDFs ready',
                          style: Theme.of(context)
                              .textTheme
                              .labelSmall
                              ?.copyWith(
                                color: complete
                                    ? const Color(0xFF7FF0CB)
                                    : const Color(0xFFFFD48A),
                                fontSize: 8.5,
                              ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Pressable(
                onTap: onEdit,
                borderRadius: 13,
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.12),
                    ),
                  ),
                  child: const Icon(
                    Icons.edit_outlined,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.business_outlined,
                  size: 15,
                  color: Colors.white.withValues(alpha: 0.5),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    profile.companyName.trim().isEmpty
                        ? 'No company added yet'
                        : profile.companyName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.72),
                        ),
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 17,
                  color: Colors.white.withValues(alpha: 0.35),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.profile});

  final Profile profile;

  @override
  Widget build(BuildContext context) {
    final logo = profile.logoPath;
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          colors: [Color(0xFF2F97FF), Color(0xFF1766C2)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.22),
          width: 1.5,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: logo == null
          ? Center(
              child: Text(
                profile.initials,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            )
          : StoredReceiptImage(
              relativePath: logo,
              width: 56,
              height: 56,
              fit: BoxFit.cover,
              borderRadius: 28,
            ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.destructive = false,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final color = destructive ? t.coral : t.primary;
    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, size: 17, color: color),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: destructive ? t.coral : t.ink,
                        fontWeight: FontWeight.w600,
                      ),
                ),
                if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
                  const SizedBox(height: 1),
                  Text(
                    subtitle!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: t.muted,
                          fontSize: 9,
                          height: 1.35,
                        ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 8),
            trailing!,
          ] else if (onTap != null)
            Icon(Icons.chevron_right_rounded, size: 19, color: t.faint),
        ],
      ),
    );
    if (onTap == null) return row;
    return Pressable(onTap: onTap, borderRadius: 18, child: row);
  }
}

class _GroupDivider extends StatelessWidget {
  const _GroupDivider();

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Divider(
      height: 1,
      thickness: 1,
      indent: 59,
      endIndent: 14,
      color: t.border.withValues(alpha: 0.8),
    );
  }
}

class _InlineSwitch extends StatelessWidget {
  const _InlineSwitch({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: t.ink,
                      fontWeight: FontWeight.w600,
                    ),
              ),
              Text(
                subtitle,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: t.muted,
                      fontSize: 9,
                    ),
              ),
            ],
          ),
        ),
        ModernSwitch(value: value, onChanged: onChanged),
      ],
    );
  }
}

class _ThemeChoice extends StatelessWidget {
  const _ThemeChoice({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Expanded(
      child: Pressable(
        onTap: onTap,
        borderRadius: 13,
        child: AnimatedContainer(
          duration: AppMotion.fast,
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? t.primary.withValues(alpha: 0.09) : t.surfaceRaised,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: selected ? t.primary.withValues(alpha: 0.35) : t.border,
            ),
          ),
          child: Column(
            children: [
              Icon(icon, size: 18, color: selected ? t.primary : t.muted),
              const SizedBox(height: 3),
              Text(
                label,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: selected ? t.primary : t.muted,
                      fontWeight: FontWeight.w600,
                      fontSize: 9,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FormulaRow extends StatelessWidget {
  const _FormulaRow({
    required this.label,
    required this.formula,
    required this.note,
  });

  final String label;
  final String formula;
  final String note;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: t.surfaceRaised,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: t.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                label.toUpperCase(),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: t.primary,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                      fontSize: 8.5,
                    ),
              ),
              const Spacer(),
              Text(
                formula,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: t.ink,
                      fontWeight: FontWeight.w600,
                      fontSize: 9,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            note,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: t.muted,
                  height: 1.45,
                ),
          ),
        ],
      ),
    );
  }
}

class _FavoriteCategorySheet extends StatefulWidget {
  const _FavoriteCategorySheet({required this.initial});

  final Set<ExpenseCategory> initial;

  @override
  State<_FavoriteCategorySheet> createState() => _FavoriteCategorySheetState();
}

class _FavoriteCategorySheetState extends State<_FavoriteCategorySheet> {
  late final Set<ExpenseCategory> _selected = {...widget.initial};
  static const _max = 8;

  void _toggle(ExpenseCategory category) {
    setState(() {
      if (_selected.contains(category)) {
        if (_selected.length == 1) {
          showAppSnack(context, 'Keep at least one shortcut.', error: true);
          return;
        }
        _selected.remove(category);
      } else {
        if (_selected.length >= _max) {
          showAppSnack(
            context,
            'Up to $_max shortcuts fit on the dashboard.',
            error: true,
          );
          return;
        }
        _selected.add(category);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.86,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SheetHandle(),
            SheetTitle(
              title: 'Quick-add shortcuts',
              subtitle:
                  'Choose up to $_max categories for the dashboard. ${_selected.length} selected.',
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final category in ExpenseCategory.values)
                        _CategoryChoiceChip(
                          category: category,
                          selected: _selected.contains(category),
                          onTap: () => _toggle(category),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: PrimaryButton(
                label: 'Save shortcuts',
                icon: Icons.check_rounded,
                onPressed: () => Navigator.of(context).pop(
                  [
                    for (final category in ExpenseCategory.values)
                      if (_selected.contains(category)) category.code,
                  ],
                ),
              ),
            ),
            Center(
              child: Text(
                'The dashboard shows these in the order above, capped at five.',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: t.faint,
                      fontSize: 8.5,
                    ),
              ),
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }
}

class _CategoryChoiceChip extends StatelessWidget {
  const _CategoryChoiceChip({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final ExpenseCategory category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Pressable(
      onTap: onTap,
      borderRadius: 12,
      child: AnimatedContainer(
        duration: AppMotion.fast,
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? t.primary.withValues(alpha: 0.1) : t.surfaceRaised,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? t.primary.withValues(alpha: 0.4) : t.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (selected) ...[
              Icon(Icons.check_rounded, size: 13, color: t.primary),
              const SizedBox(width: 4),
            ],
            Text(
              category.label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: selected ? t.primary : t.muted,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

IconData _paymentIcon(PaymentMethod method) => switch (method) {
      PaymentMethod.cash => Icons.payments_outlined,
      PaymentMethod.upi => Icons.qr_code_2_rounded,
      PaymentMethod.card => Icons.credit_card_rounded,
      PaymentMethod.bankTransfer => Icons.account_balance_outlined,
      PaymentMethod.other => Icons.more_horiz_rounded,
    };

String _bytesLabel(int? bytes) {
  if (bytes == null) return '…';
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}

extension _StringIfEmpty on String {
  String ifEmpty(String fallback) => trim().isEmpty ? fallback : this;
}

Future<void> openProfileEditor(BuildContext context) async {
  final saved = await Navigator.of(context).push<bool>(
    MaterialPageRoute(builder: (_) => const ProfileEditorScreen()),
  );
  if (saved == true && context.mounted) {
    showAppSnack(context, 'Profile saved. Statements are up to date.');
  }
}

class ProfileEditorScreen extends StatefulWidget {
  const ProfileEditorScreen({super.key});

  @override
  State<ProfileEditorScreen> createState() => _ProfileEditorScreenState();
}

class _ProfileEditorScreenState extends State<ProfileEditorScreen> {
  late final Profile _initial = AppScope.read(context).profile;
  late final _name = TextEditingController(text: _initial.employeeName);
  late final _code = TextEditingController(text: _initial.employeeCode);
  late final _designation = TextEditingController(text: _initial.designation);
  late final _department = TextEditingController(text: _initial.department);
  late final _company = TextEditingController(text: _initial.companyName);
  late final _address = TextEditingController(text: _initial.companyAddress);
  XFile? _newLogo;
  bool _removeLogo = false;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    _designation.dispose();
    _department.dispose();
    _company.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _pickLogo() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        imageQuality: 88,
      );
      if (picked == null || !mounted) return;
      setState(() {
        _newLogo = picked;
        _removeLogo = false;
      });
    } catch (error) {
      if (mounted) {
        showAppSnack(
          context,
          'Could not open the gallery: $error',
          error: true,
        );
      }
    }
  }

  Future<void> _takeLogo() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.camera,
        maxWidth: 1200,
        imageQuality: 88,
      );
      if (picked == null || !mounted) return;
      setState(() {
        _newLogo = picked;
        _removeLogo = false;
      });
    } catch (error) {
      if (mounted) {
        showAppSnack(
          context,
          'Could not open the camera: $error',
          error: true,
        );
      }
    }
  }

  Future<void> _chooseLogoSource() async {
    final action = await showAppSheet<String>(
      context,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SheetHandle(),
            const SheetTitle(
              title: 'Profile logo',
              subtitle: 'Optional. It appears on PDF statements.',
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.of(sheetContext).pop('gallery'),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take a photo'),
              onTap: () => Navigator.of(sheetContext).pop('camera'),
            ),
            if (_initial.logoPath != null || _newLogo != null)
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded),
                title: const Text('Remove logo'),
                onTap: () => Navigator.of(sheetContext).pop('remove'),
              ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
    if (!mounted) return;
    switch (action) {
      case 'gallery':
        await _pickLogo();
      case 'camera':
        await _takeLogo();
      case 'remove':
        setState(() {
          _newLogo = null;
          _removeLogo = true;
        });
    }
  }

  Future<void> _save() async {
    if (_busy) return;
    if (_name.text.trim().isEmpty) {
      showAppSnack(context, 'Add your name for statements.', error: true);
      return;
    }
    setState(() => _busy = true);
    final navigator = Navigator.of(context);
    try {
      await AppScope.read(context).saveProfile(
        employeeName: _name.text,
        employeeCode: _code.text,
        designation: _designation.text,
        department: _department.text,
        companyName: _company.text,
        companyAddress: _address.text,
        logo: _newLogo,
        removeLogo: _removeLogo,
      );
      navigator.pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      showAppSnack(context, '$error', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final savedLogo = _removeLogo ? null : _initial.logoPath;
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              const PageHeader(
                title: 'Employee profile',
                subtitle: 'Printed on every statement',
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 18),
                  children: [
                    Center(
                      child: Column(
                        children: [
                          Pressable(
                            onTap: _busy ? null : _chooseLogoSource,
                            borderRadius: 38,
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Container(
                                  width: 84,
                                  height: 84,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: const LinearGradient(
                                      colors: [
                                        Color(0xFF2F97FF),
                                        Color(0xFF1766C2),
                                      ],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 3,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: t.primary.withValues(alpha: 0.24),
                                        blurRadius: 22,
                                        offset: const Offset(0, 10),
                                      ),
                                    ],
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: _newLogo != null
                                      ? Image.file(
                                          File(_newLogo!.path),
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, _, _) =>
                                              _initials(context),
                                        )
                                      : savedLogo != null
                                          ? StoredReceiptImage(
                                              relativePath: savedLogo,
                                              width: 84,
                                              height: 84,
                                              borderRadius: 42,
                                            )
                                          : _initials(context),
                                ),
                                Positioned(
                                  right: -2,
                                  bottom: 2,
                                  child: Container(
                                    width: 28,
                                    height: 28,
                                    decoration: BoxDecoration(
                                      color: t.surface,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: t.border),
                                    ),
                                    child: Icon(
                                      Icons.camera_alt_outlined,
                                      size: 14,
                                      color: t.primary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Tap to change the optional logo',
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(color: t.faint, fontSize: 9),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    const FieldLabel('Your name'),
                    TextField(
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        hintText: 'e.g. Arjun Sharma',
                        prefixIcon: Icon(Icons.badge_outlined, size: 19),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const FieldLabel('Employee code', optional: true),
                              TextField(
                                controller: _code,
                                textCapitalization:
                                    TextCapitalization.characters,
                                decoration: const InputDecoration(
                                  hintText: 'EMP-1042',
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const FieldLabel('Designation', optional: true),
                              TextField(
                                controller: _designation,
                                textCapitalization: TextCapitalization.words,
                                decoration: const InputDecoration(
                                  hintText: 'Engineer',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const FieldLabel('Department', optional: true),
                    TextField(
                      controller: _department,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        hintText: 'Operations',
                        prefixIcon: Icon(Icons.groups_outlined, size: 19),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const FieldLabel('Company'),
                    TextField(
                      controller: _company,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        hintText: 'Company or organisation',
                        prefixIcon: Icon(Icons.business_outlined, size: 19),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const FieldLabel('Company address', optional: true),
                    TextField(
                      controller: _address,
                      textCapitalization: TextCapitalization.sentences,
                      maxLines: 2,
                      minLines: 2,
                      decoration: const InputDecoration(
                        hintText: 'Address shown under the company name',
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: t.canvasAlt.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: t.border),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.lock_outline_rounded, size: 16, color: t.faint),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'These details stay on this device and appear only in PDFs and backups you create.',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
                                    color: t.muted,
                                    height: 1.45,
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
              Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                decoration: BoxDecoration(
                  color: t.surface.withValues(alpha: 0.94),
                  border: Border(top: BorderSide(color: t.border)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: PrimaryButton(
                        label: 'Cancel',
                        variant: ButtonVariant.tonal,
                        compact: true,
                        onPressed: _busy ? null : () => Navigator.of(context).pop(),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: PrimaryButton(
                        label: 'Save profile',
                        icon: Icons.check_rounded,
                        compact: true,
                        loading: _busy,
                        onPressed: _save,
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

  Widget _initials(BuildContext context) {
    final name = _name.text.trim();
    final initials = name.isEmpty
        ? 'TE'
        : name
            .split(RegExp(r'\s+'))
            .where((part) => part.isNotEmpty)
            .take(2)
            .map((part) => part[0].toUpperCase())
            .join();
    return Center(
      child: Text(
        initials,
        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}
