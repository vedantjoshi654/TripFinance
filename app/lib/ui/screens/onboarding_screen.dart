import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../theme/app_theme.dart';
import '../widgets/common.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _page = PageController();
  final _name = TextEditingController();
  final _code = TextEditingController();
  final _designation = TextEditingController();
  final _company = TextEditingController();
  int _index = 0;
  bool _busy = false;
  String _theme = 'light';
  bool _sample = false;

  @override
  void dispose() {
    _page.dispose();
    _name.dispose();
    _code.dispose();
    _designation.dispose();
    _company.dispose();
    super.dispose();
  }

  void _go(int index) {
    setState(() => _index = index);
    _page.animateToPage(
      index,
      duration: const Duration(milliseconds: 460),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _finish() async {
    if (_busy) return;
    setState(() => _busy = true);
    final controller = AppScope.read(context);
    try {
      await controller.updateSettings((settings) {
        settings.themeMode = _theme;
      });
      await controller.completeOnboarding(
        profile: controller.profile
          ..employeeName = _name.text.trim()
          ..employeeCode = _code.text.trim()
          ..designation = _designation.text.trim()
          ..companyName = _company.text.trim(),
      );
      if (_sample) {
        await controller.loadSampleTour();
      }
    } catch (error) {
      if (mounted) {
        setState(() => _busy = false);
        showAppSnack(context, '$error', error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 8, 12, 0),
                child: Row(
                  children: [
                    _brandMark(size: 34),
                    const SizedBox(width: 10),
                    Text(
                      'Tour Expense',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                          ),
                    ),
                    const Spacer(),
                    if (_index < 2)
                      TextButton(
                        onPressed: () => _go(2),
                        child: const Text('Skip'),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: PageView(
                  controller: _page,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    _WelcomePage(onNext: () => _go(1)),
                    _ProfilePage(
                      name: _name,
                      code: _code,
                      designation: _designation,
                      company: _company,
                      onNext: () => _go(2),
                      onBack: () => _go(0),
                    ),
                    _ReadyPage(
                      theme: _theme,
                      sample: _sample,
                      busy: _busy,
                      onTheme: (value) => setState(() => _theme = value),
                      onSample: (value) => setState(() => _sample = value),
                      onBack: () => _go(1),
                      onFinish: _finish,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(0, 4, 0, 18),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < 3; i++)
                      AnimatedContainer(
                        duration: AppMotion.medium,
                        curve: Curves.easeOutCubic,
                        width: i == _index ? 24 : 7,
                        height: 7,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          color: i == _index ? t.primary : t.border,
                          borderRadius: BorderRadius.circular(8),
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
}

class _WelcomePage extends StatelessWidget {
  const _WelcomePage({required this.onNext});

  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 18, 24, 12),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - 30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Reveal(
                  child: _HeroArt(),
                ),
                const SizedBox(height: 30),
                const Reveal(
                  index: 1,
                  child: StatusPill(
                    label: 'OFFLINE · PRIVATE · ON-DEVICE',
                    icon: Icons.lock_outline_rounded,
                  ),
                ),
                const SizedBox(height: 16),
                Reveal(
                  index: 2,
                  child: Text(
                    'Every tour rupee,\naccounted for.',
                    style: Theme.of(context).textTheme.displaySmall?.copyWith(
                          height: 1.05,
                          letterSpacing: -1.6,
                        ),
                  ),
                ),
                const SizedBox(height: 14),
                Reveal(
                  index: 3,
                  child: Text(
                    'Track advances, expenses and refunds across multiple tours. '
                    'Know exactly what to return or claim — then export a clean statement.',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: t.muted,
                          height: 1.55,
                        ),
                  ),
                ),
                const SizedBox(height: 22),
                const Reveal(
                  index: 4,
                  child: Row(
                    children: [
                      _Feature(
                        icon: Icons.bolt_rounded,
                        title: 'Quick add',
                        caption: 'Seconds per entry',
                      ),
                      SizedBox(width: 10),
                      _Feature(
                        icon: Icons.receipt_long_rounded,
                        title: 'Receipts',
                        caption: 'Stored on device',
                      ),
                      SizedBox(width: 10),
                      _Feature(
                        icon: Icons.picture_as_pdf_rounded,
                        title: 'PDF',
                        caption: 'Share-ready',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 30),
                PrimaryButton(
                  label: 'Set up my workspace',
                  icon: Icons.arrow_forward_rounded,
                  onPressed: onNext,
                ),
                const SizedBox(height: 10),
                Center(
                  child: Text(
                    'No account, no cloud, no subscription.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: t.faint,
                        ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _HeroArt extends StatelessWidget {
  const _HeroArt();

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return AspectRatio(
      aspectRatio: 1.55,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          gradient: const LinearGradient(
            colors: [Color(0xFF0B2039), Color(0xFF12508E)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: t.primary.withValues(alpha: 0.27),
              blurRadius: 38,
              offset: const Offset(0, 20),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Positioned(
              top: -70,
              right: -40,
              child: Container(
                width: 230,
                height: 230,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      const Color(0xFF4CA7FF).withValues(alpha: 0.45),
                      const Color(0xFF4CA7FF).withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: -30,
              bottom: -110,
              child: Container(
                width: 240,
                height: 240,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      const Color(0xFF3AD29F).withValues(alpha: 0.2),
                      const Color(0xFF3AD29F).withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _brandMark(size: 26),
                      const SizedBox(width: 8),
                      Text(
                        'TOUR FINANCE',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: Colors.white.withValues(alpha: 0.78),
                              letterSpacing: 1.4,
                              fontSize: 9,
                            ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          'LIVE',
                          style: TextStyle(
                            color: Color(0xFF6EE7B7),
                            fontSize: 8.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.9,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    'Pune',
                    style: Theme.of(context).textTheme.displayMedium?.copyWith(
                          color: Colors.white,
                          fontSize: 38,
                          letterSpacing: -1.6,
                        ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Client visit · 3 days',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.62),
                        ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.1),
                      ),
                    ),
                    child: Row(
                      children: [
                        _artStat('GIVEN', '₹6,000', Colors.white),
                        _artDivider(),
                        _artStat('SPENT', '₹6,300', Colors.white),
                        _artDivider(),
                        _artStat(
                          'BALANCE',
                          '−₹300',
                          const Color(0xFFFFB4AD),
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
    );
  }

  Widget _artStat(String label, String value, Color color) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.48),
              fontSize: 7,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.9,
            ),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 14,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _artDivider() => Container(
        width: 1,
        height: 24,
        margin: const EdgeInsets.symmetric(horizontal: 10),
        color: Colors.white.withValues(alpha: 0.1),
      );
}

class _Feature extends StatelessWidget {
  const _Feature({
    required this.icon,
    required this.title,
    required this.caption,
  });

  final IconData icon;
  final String title;
  final String caption;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: t.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: t.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 19, color: t.primary),
            const SizedBox(height: 9),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: t.ink,
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 1),
            Text(
              caption,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: t.faint,
                    fontSize: 8.5,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfilePage extends StatelessWidget {
  const _ProfilePage({
    required this.name,
    required this.code,
    required this.designation,
    required this.company,
    required this.onNext,
    required this.onBack,
  });

  final TextEditingController name;
  final TextEditingController code;
  final TextEditingController designation;
  final TextEditingController company;
  final VoidCallback onNext;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 6),
          Row(
            children: [
              AppIconButton(
                icon: const Icon(Icons.arrow_back_rounded, size: 20),
                onPressed: onBack,
              ),
              const Spacer(),
              StatusPill(
                label: 'STEP 2 OF 3',
                color: t.primary,
                icon: Icons.person_outline_rounded,
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            'Make statements\nlook professional.',
            style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                  height: 1.1,
                  letterSpacing: -1.2,
                ),
          ),
          const SizedBox(height: 10),
          Text(
            'These details appear on PDF statements and settlement reports. You can change them any time in Settings.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: t.muted,
                  height: 1.5,
                ),
          ),
          const SizedBox(height: 24),
          SoftCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                _field(
                  context,
                  label: 'Your name',
                  controller: name,
                  hint: 'e.g. Arjun Sharma',
                  icon: Icons.badge_outlined,
                  textCapitalization: TextCapitalization.words,
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _field(
                        context,
                        label: 'Employee code',
                        controller: code,
                        hint: 'EMP-1042',
                        optional: true,
                        textCapitalization: TextCapitalization.characters,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _field(
                        context,
                        label: 'Designation',
                        controller: designation,
                        hint: 'Engineer',
                        optional: true,
                        textCapitalization: TextCapitalization.words,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _field(
                  context,
                  label: 'Company',
                  controller: company,
                  hint: 'Company or organisation name',
                  optional: true,
                  icon: Icons.business_outlined,
                  textCapitalization: TextCapitalization.words,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: t.canvasAlt.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: t.border),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline_rounded, size: 18, color: t.faint),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Optional fields are fine. The PDF stays usable without them.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: t.muted,
                        ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          PrimaryButton(
            label: 'Continue',
            icon: Icons.arrow_forward_rounded,
            onPressed: onNext,
          ),
        ],
      ),
    );
  }

  Widget _field(
    BuildContext context, {
    required String label,
    required TextEditingController controller,
    required String hint,
    bool optional = false,
    IconData? icon,
    TextCapitalization textCapitalization = TextCapitalization.none,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(label, optional: optional),
        TextField(
          controller: controller,
          textCapitalization: textCapitalization,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: icon == null ? null : Icon(icon, size: 19),
          ),
        ),
      ],
    );
  }
}

class _ReadyPage extends StatelessWidget {
  const _ReadyPage({
    required this.theme,
    required this.sample,
    required this.busy,
    required this.onTheme,
    required this.onSample,
    required this.onBack,
    required this.onFinish,
  });

  final String theme;
  final bool sample;
  final bool busy;
  final ValueChanged<String> onTheme;
  final ValueChanged<bool> onSample;
  final VoidCallback onBack;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 6),
          Row(
            children: [
              AppIconButton(
                icon: const Icon(Icons.arrow_back_rounded, size: 20),
                onPressed: onBack,
              ),
              const Spacer(),
              StatusPill(
                label: 'STEP 3 OF 3',
                color: t.mint,
                icon: Icons.check_circle_outline_rounded,
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            'Ready when\nyou are.',
            style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                  height: 1.1,
                  letterSpacing: -1.2,
                ),
          ),
          const SizedBox(height: 10),
          Text(
            'Choose how the app should look, then start a tour or explore the sample acceptance tour.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: t.muted,
                  height: 1.5,
                ),
          ),
          const SizedBox(height: 22),
          const SectionHeading(title: 'Appearance'),
          const SizedBox(height: 10),
          Row(
            children: [
              _ThemeChoice(
                title: 'System',
                icon: Icons.brightness_auto_rounded,
                selected: theme == 'system',
                onTap: () => onTheme('system'),
              ),
              const SizedBox(width: 10),
              _ThemeChoice(
                title: 'Light',
                icon: Icons.light_mode_rounded,
                selected: theme == 'light',
                onTap: () => onTheme('light'),
              ),
              const SizedBox(width: 10),
              _ThemeChoice(
                title: 'Dark',
                icon: Icons.dark_mode_rounded,
                selected: theme == 'dark',
                onTap: () => onTheme('dark'),
              ),
            ],
          ),
          const SizedBox(height: 22),
          SoftCard(
            color: t.primary.withValues(alpha: 0.06),
            borderColor: t.primary.withValues(alpha: 0.16),
            onTap: () => onSample(!sample),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: t.primary.withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.science_outlined,
                    color: t.primary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Explore a sample tour',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '₹6,000 given · ₹6,300 spent · ₹300 to claim',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: t.muted,
                            ),
                      ),
                    ],
                  ),
                ),
                ModernSwitch(value: sample, onChanged: onSample),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: t.canvasAlt.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: t.border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.shield_outlined, size: 18, color: t.mint),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Your data stays on this phone. Create a backup from Settings before changing devices.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: t.muted,
                          height: 1.45,
                        ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 26),
          PrimaryButton(
            label: sample ? 'Start with sample tour' : 'Open my workspace',
            icon: Icons.arrow_forward_rounded,
            loading: busy,
            onPressed: onFinish,
          ),
        ],
      ),
    );
  }
}

class _ThemeChoice extends StatelessWidget {
  const _ThemeChoice({
    required this.title,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Expanded(
      child: Pressable(
        onTap: onTap,
        borderRadius: 16,
        child: AnimatedContainer(
          duration: AppMotion.fast,
          padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 8),
          decoration: BoxDecoration(
            color: selected
                ? t.primary.withValues(alpha: 0.1)
                : t.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? t.primary : t.border,
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Column(
            children: [
              Icon(icon, size: 20, color: selected ? t.primary : t.muted),
              const SizedBox(height: 7),
              Text(
                title,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: selected ? t.primary : t.muted,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Widget _brandMark({double size = 40}) {
  return Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFF2F97FF), Color(0xFF1766C2)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(size * 0.32),
    ),
    child: Icon(
      Icons.flight_takeoff_rounded,
      color: Colors.white,
      size: size * 0.52,
    ),
  );
}
