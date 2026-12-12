import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_scope.dart';
import 'state/app_controller.dart';
import 'theme/app_theme.dart';
import 'ui/screens/dashboard_screen.dart';
import 'ui/screens/expenses_screen.dart';
import 'ui/screens/onboarding_screen.dart';
import 'ui/screens/reports_screen.dart';
import 'ui/screens/settings_screen.dart';
import 'ui/screens/tour_form_screen.dart';
import 'ui/widgets/common.dart';
import 'ui/widgets/quick_add_sheet.dart';

class TourExpenseApp extends StatelessWidget {
  const TourExpenseApp({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      controller: controller,
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          final mode = switch (controller.settings.themeMode) {
            'light' => ThemeMode.light,
            'dark' => ThemeMode.dark,
            _ => ThemeMode.system,
          };
          return MaterialApp(
            title: 'Tour Expense Tracker',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.build(Brightness.light),
            darkTheme: AppTheme.build(Brightness.dark),
            themeMode: mode,
            builder: (context, child) {
              final media = MediaQuery.of(context);
              return MediaQuery(
                data: media.copyWith(
                  textScaler: media.textScaler.clamp(
                    minScaleFactor: 0.9,
                    maxScaleFactor: 1.3,
                  ),
                ),
                child: child ?? const SizedBox.shrink(),
              );
            },
            home: controller.data.settings.onboardingComplete
                ? const AppShell()
                : const OnboardingScreen(),
          );
        },
      ),
    );
  }
}

class BootstrapApp extends StatefulWidget {
  const BootstrapApp({super.key});

  @override
  State<BootstrapApp> createState() => _BootstrapAppState();
}

class _BootstrapAppState extends State<BootstrapApp> {
  late final Future<AppController> _boot = AppController.boot();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AppController>(
      future: _boot,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const _BootScreen();
        }
        if (snapshot.hasError || snapshot.data == null) {
          return _BootError(
            message: '${snapshot.error ?? 'Unknown startup error.'}',
            onRetry: () => setState(() {}),
          );
        }
        return TourExpenseApp(controller: snapshot.data!);
      },
    );
  }
}

class _BootScreen extends StatelessWidget {
  const _BootScreen();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(Brightness.light),
      darkTheme: AppTheme.build(Brightness.dark),
      home: Scaffold(
        body: AppBackground(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    gradient: const LinearGradient(
                      colors: [Color(0xFF2688F5), Color(0xFF1766C2)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF2688F5).withValues(alpha: 0.32),
                        blurRadius: 34,
                        offset: const Offset(0, 14),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.flight_takeoff_rounded,
                    color: Colors.white,
                    size: 38,
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  'Tour Expense Tracker',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 6),
                Text(
                  'Opening your local workspace…',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 26),
                const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.2),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BootError extends StatelessWidget {
  const _BootError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(Brightness.light),
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline_rounded, size: 44),
                const SizedBox(height: 16),
                Text(
                  'The app could not start',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Text(message, textAlign: TextAlign.center),
                const SizedBox(height: 20),
                FilledButton(onPressed: onRetry, child: const Text('Try again')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  static const _destinations = [
    (icon: Icons.space_dashboard_outlined, active: Icons.space_dashboard_rounded, label: 'Dashboard'),
    (icon: Icons.receipt_long_outlined, active: Icons.receipt_long_rounded, label: 'Expenses'),
    (icon: Icons.insert_chart_outlined_rounded, active: Icons.insert_chart_rounded, label: 'Reports'),
    (icon: Icons.tune_rounded, active: Icons.tune_rounded, label: 'Settings'),
  ];

  void _select(int index) {
    if (_index == index) return;
    setState(() => _index = index);
    hapticTap(context);
  }

  Future<void> _quickAdd() async {
    final controller = AppScope.read(context);
    final tour = controller.activeTour;
    if (tour == null) {
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const TourFormScreen()),
      );
      return;
    }
    await showQuickAdd(context, tour: tour);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Scaffold(
      extendBody: true,
      body: AppBackground(
        child: SafeArea(
          bottom: false,
          child: IndexedStack(
            index: _index,
            children: const [
              DashboardScreen(),
              ExpensesScreen(),
              ReportsScreen(),
              SettingsScreen(),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _AppNavBar(
        index: _index,
        destinations: _destinations,
        onSelect: _select,
        onAdd: _quickAdd,
        tokens: t,
      ),
    );
  }
}

class _AppNavBar extends StatelessWidget {
  const _AppNavBar({
    required this.index,
    required this.destinations,
    required this.onSelect,
    required this.onAdd,
    required this.tokens,
  });

  final int index;
  final List<({IconData icon, IconData active, String label})> destinations;
  final ValueChanged<int> onSelect;
  final VoidCallback onAdd;
  final AppTokens tokens;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(14, 0, 14, 10 + bottom * 0.35),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: Container(
            height: 70,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: tokens.isDark
                    ? [
                        const Color(0xFF162740).withValues(alpha: 0.78),
                        const Color(0xFF0E1B2D).withValues(alpha: 0.86),
                      ]
                    : [
                        Colors.white.withValues(alpha: 0.82),
                        const Color(0xFFF0F6FF).withValues(alpha: 0.76),
                      ],
              ),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: tokens.glassBorder, width: 1.1),
              boxShadow: [
                BoxShadow(
                  color: (tokens.isDark ? Colors.black : const Color(0xFF1766C2))
                      .withValues(alpha: tokens.isDark ? 0.38 : 0.11),
                  blurRadius: 28,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Row(
              children: [
                _navItem(context, 0),
                _navItem(context, 1),
                Expanded(
                  child: Center(
                    child: Semantics(
                      button: true,
                      label: 'Add expense',
                      child: Pressable(
                        onTap: onAdd,
                        borderRadius: 22,
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [tokens.primary, tokens.primaryDeep],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.32),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: tokens.primary.withValues(alpha: 0.4),
                                blurRadius: 16,
                                offset: const Offset(0, 7),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.add_rounded,
                            color: Colors.white,
                            size: 27,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                _navItem(context, 2),
                _navItem(context, 3),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _navItem(BuildContext context, int itemIndex) {
    final destination = destinations[itemIndex];
    final selected = index == itemIndex;
    final color = selected ? tokens.primary : tokens.faint;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: destination.label,
        child: InkWell(
          onTap: () => onSelect(itemIndex),
          splashColor: tokens.primary.withValues(alpha: 0.06),
          highlightColor: tokens.primary.withValues(alpha: 0.04),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: AppMotion.fast,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: selected
                      ? tokens.primary.withValues(alpha: 0.1)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  selected ? destination.active : destination.icon,
                  size: 21,
                  color: color,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                destination.label,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: color,
                      fontSize: 8.5,
                      letterSpacing: 0.1,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<T?> openAppPage<T>(BuildContext context, Widget page) async {
  return Navigator.of(context).push<T>(
    PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 360),
      reverseTransitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.025, 0.012),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    ),
  );
}

void configureSystemChrome() {
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
}
