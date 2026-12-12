import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({
    required this.canvas,
    required this.canvasAlt,
    required this.surface,
    required this.surfaceRaised,
    required this.border,
    required this.ink,
    required this.muted,
    required this.faint,
    required this.primary,
    required this.primaryDeep,
    required this.mint,
    required this.mintSoft,
    required this.coral,
    required this.coralSoft,
    required this.amber,
    required this.amberSoft,
    required this.heroStart,
    required this.heroEnd,
    required this.heroGlow,
    required this.snackBackground,
    required this.snackForeground,
  });

  final Color canvas;
  final Color canvasAlt;
  final Color surface;
  final Color surfaceRaised;
  final Color border;
  final Color ink;
  final Color muted;
  final Color faint;
  final Color primary;
  final Color primaryDeep;
  final Color mint;
  final Color mintSoft;
  final Color coral;
  final Color coralSoft;
  final Color amber;
  final Color amberSoft;
  final Color heroStart;
  final Color heroEnd;
  final Color heroGlow;
  final Color snackBackground;
  final Color snackForeground;

  static const light = AppTokens(
    canvas: Color(0xFFF5FAFF),
    canvasAlt: Color(0xFFEAF3FF),
    surface: Color(0xFFFFFFFF),
    surfaceRaised: Color(0xFFF7FBFF),
    border: Color(0xFFDFE8F1),
    ink: Color(0xFF111820),
    muted: Color(0xFF647381),
    faint: Color(0xFF8FA0B2),
    primary: Color(0xFF2688F5),
    primaryDeep: Color(0xFF1766C2),
    mint: Color(0xFF1B9F7A),
    mintSoft: Color(0xFFE8F8F2),
    coral: Color(0xFFB42318),
    coralSoft: Color(0xFFFDECEC),
    amber: Color(0xFFB26A00),
    amberSoft: Color(0xFFFFF4E0),
    heroStart: Color(0xFF12468A),
    heroEnd: Color(0xFF2688F5),
    heroGlow: Color(0xFF7CC4FF),
    snackBackground: Color(0xFF111820),
    snackForeground: Color(0xFFF5FAFF),
  );

  static const dark = AppTokens(
    canvas: Color(0xFF070D17),
    canvasAlt: Color(0xFF101D30),
    surface: Color(0xFF101A29),
    surfaceRaised: Color(0xFF162438),
    border: Color(0xFF243750),
    ink: Color(0xFFEEF5FD),
    muted: Color(0xFF96AAC0),
    faint: Color(0xFF667C94),
    primary: Color(0xFF4BA2FF),
    primaryDeep: Color(0xFF1E75DB),
    mint: Color(0xFF3AD29F),
    mintSoft: Color(0xFF102E27),
    coral: Color(0xFFFF7B72),
    coralSoft: Color(0xFF351918),
    amber: Color(0xFFFFB74D),
    amberSoft: Color(0xFF2D2212),
    heroStart: Color(0xFF0A1D38),
    heroEnd: Color(0xFF154E96),
    heroGlow: Color(0xFF3E9CFF),
    snackBackground: Color(0xFF1A283A),
    snackForeground: Color(0xFFF5FAFF),
  );

  Color get glassFill => isDark
      ? const Color(0xFF122034).withValues(alpha: 0.72)
      : Colors.white.withValues(alpha: 0.76);

  Color get glassFillStrong => isDark
      ? const Color(0xFF14243B).withValues(alpha: 0.86)
      : Colors.white.withValues(alpha: 0.88);

  Color get glassTint => isDark
      ? const Color(0xFF172B46).withValues(alpha: 0.65)
      : const Color(0xFFEAF3FF).withValues(alpha: 0.72);

  Color get glassBorder => isDark
      ? Colors.white.withValues(alpha: 0.13)
      : Colors.white.withValues(alpha: 0.92);

  Color get glassHighlight => isDark
      ? Colors.white.withValues(alpha: 0.08)
      : Colors.white.withValues(alpha: 0.95);

  static AppTokens of(BuildContext context) =>
      Theme.of(context).extension<AppTokens>() ??
      (Theme.of(context).brightness == Brightness.dark ? dark : light);

  bool get isDark => canvas.computeLuminance() < 0.2;

  @override
  AppTokens copyWith({
    Color? canvas,
    Color? canvasAlt,
    Color? surface,
    Color? surfaceRaised,
    Color? border,
    Color? ink,
    Color? muted,
    Color? faint,
    Color? primary,
    Color? primaryDeep,
    Color? mint,
    Color? mintSoft,
    Color? coral,
    Color? coralSoft,
    Color? amber,
    Color? amberSoft,
    Color? heroStart,
    Color? heroEnd,
    Color? heroGlow,
    Color? snackBackground,
    Color? snackForeground,
  }) {
    return AppTokens(
      canvas: canvas ?? this.canvas,
      canvasAlt: canvasAlt ?? this.canvasAlt,
      surface: surface ?? this.surface,
      surfaceRaised: surfaceRaised ?? this.surfaceRaised,
      border: border ?? this.border,
      ink: ink ?? this.ink,
      muted: muted ?? this.muted,
      faint: faint ?? this.faint,
      primary: primary ?? this.primary,
      primaryDeep: primaryDeep ?? this.primaryDeep,
      mint: mint ?? this.mint,
      mintSoft: mintSoft ?? this.mintSoft,
      coral: coral ?? this.coral,
      coralSoft: coralSoft ?? this.coralSoft,
      amber: amber ?? this.amber,
      amberSoft: amberSoft ?? this.amberSoft,
      heroStart: heroStart ?? this.heroStart,
      heroEnd: heroEnd ?? this.heroEnd,
      heroGlow: heroGlow ?? this.heroGlow,
      snackBackground: snackBackground ?? this.snackBackground,
      snackForeground: snackForeground ?? this.snackForeground,
    );
  }

  @override
  AppTokens lerp(AppTokens? other, double t) {
    if (other == null) return this;
    return AppTokens(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      canvasAlt: Color.lerp(canvasAlt, other.canvasAlt, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceRaised: Color.lerp(surfaceRaised, other.surfaceRaised, t)!,
      border: Color.lerp(border, other.border, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      faint: Color.lerp(faint, other.faint, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      primaryDeep: Color.lerp(primaryDeep, other.primaryDeep, t)!,
      mint: Color.lerp(mint, other.mint, t)!,
      mintSoft: Color.lerp(mintSoft, other.mintSoft, t)!,
      coral: Color.lerp(coral, other.coral, t)!,
      coralSoft: Color.lerp(coralSoft, other.coralSoft, t)!,
      amber: Color.lerp(amber, other.amber, t)!,
      amberSoft: Color.lerp(amberSoft, other.amberSoft, t)!,
      heroStart: Color.lerp(heroStart, other.heroStart, t)!,
      heroEnd: Color.lerp(heroEnd, other.heroEnd, t)!,
      heroGlow: Color.lerp(heroGlow, other.heroGlow, t)!,
      snackBackground: Color.lerp(snackBackground, other.snackBackground, t)!,
      snackForeground: Color.lerp(snackForeground, other.snackForeground, t)!,
    );
  }
}

class AppTheme {
  const AppTheme._();

  static ThemeData build(Brightness brightness) {
    final t = brightness == Brightness.dark ? AppTokens.dark : AppTokens.light;
    final scheme = ColorScheme(
      brightness: brightness,
      primary: t.primary,
      onPrimary:
          brightness == Brightness.dark ? const Color(0xFF04111F) : Colors.white,
      primaryContainer: t.canvasAlt,
      onPrimaryContainer: t.ink,
      secondary: t.primaryDeep,
      onSecondary: Colors.white,
      secondaryContainer: t.canvasAlt,
      onSecondaryContainer: t.ink,
      tertiary: t.mint,
      onTertiary:
          brightness == Brightness.dark ? const Color(0xFF04110C) : Colors.white,
      error: t.coral,
      onError: Colors.white,
      surface: t.surface,
      onSurface: t.ink,
      surfaceContainerHighest: t.canvasAlt,
      onSurfaceVariant: t.muted,
      outline: t.border,
      outlineVariant: t.border,
      shadow: Colors.black,
      scrim: Colors.black,
      inverseSurface: t.snackBackground,
      onInverseSurface: t.snackForeground,
      inversePrimary: t.primaryDeep,
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: 'Inter',
      splashFactory: InkRipple.splashFactory,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
    );

    final text = _textTheme(t);
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: t.border),
    );

    return base.copyWith(
      scaffoldBackgroundColor: t.canvas,
      canvasColor: t.canvas,
      cardColor: t.surface,
      dividerColor: t.border,
      disabledColor: t.faint,
      extensions: [t],
      textTheme: text,
      primaryTextTheme: text,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: t.ink),
        titleTextStyle: text.titleLarge,
        systemOverlayStyle: brightness == Brightness.dark
            ? SystemUiOverlayStyle.light.copyWith(
                statusBarColor: Colors.transparent,
                systemNavigationBarColor: Colors.transparent,
              )
            : SystemUiOverlayStyle.dark.copyWith(
                statusBarColor: Colors.transparent,
                systemNavigationBarColor: Colors.transparent,
              ),
      ),
      cardTheme: CardThemeData(
        color: t.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: t.border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: t.surfaceRaised,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: t.primary, width: 1.5),
        ),
        errorBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: t.coral, width: 1.2),
        ),
        focusedErrorBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: t.coral, width: 1.5),
        ),
        hintStyle: text.bodyMedium?.copyWith(color: t.faint),
        labelStyle: text.bodyMedium?.copyWith(color: t.muted),
        floatingLabelStyle: text.labelMedium?.copyWith(color: t.primary),
        errorStyle: text.bodySmall?.copyWith(color: t.coral),
        prefixIconColor: t.muted,
        suffixIconColor: t.muted,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return t.primary.withValues(alpha: 0.35);
            }
            return t.primary;
          }),
          foregroundColor: const WidgetStatePropertyAll(Colors.white),
          elevation: const WidgetStatePropertyAll(0),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          ),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          textStyle: WidgetStatePropertyAll(
            text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStatePropertyAll(t.ink),
          side: WidgetStatePropertyAll(BorderSide(color: t.border)),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          ),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          textStyle: WidgetStatePropertyAll(
            text.labelLarge?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStatePropertyAll(t.primary),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          ),
          textStyle: WidgetStatePropertyAll(
            text.labelLarge?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStatePropertyAll(t.ink),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: t.surfaceRaised,
        selectedColor: t.primary,
        disabledColor: t.canvasAlt,
        side: BorderSide(color: t.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        labelStyle: text.labelMedium,
        secondaryLabelStyle: text.labelMedium?.copyWith(color: Colors.white),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        showCheckmark: false,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: t.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        titleTextStyle: text.titleLarge,
        contentTextStyle: text.bodyMedium,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: t.surface,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: t.surface,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        showDragHandle: false,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: t.snackBackground,
        contentTextStyle: text.bodyMedium?.copyWith(color: t.snackForeground),
        actionTextColor: t.primary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        insetPadding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        elevation: 2,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.white;
          return t.faint;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return t.primary;
          return t.canvasAlt;
        }),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: t.primary,
        linearTrackColor: t.canvasAlt,
        circularTrackColor: t.canvasAlt,
      ),
      dividerTheme: DividerThemeData(color: t.border, thickness: 1, space: 1),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: t.surface,
        headerBackgroundColor: t.primary,
        headerForegroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        dayShape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: t.surface,
        hourMinuteColor: t.surfaceRaised,
        dialBackgroundColor: t.canvasAlt,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: t.muted,
        textColor: t.ink,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: _SmoothPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.windows: _SmoothPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.linux: _SmoothPageTransitionsBuilder(),
        },
      ),
    );
  }

  static TextTheme _textTheme(AppTokens t) {
    return TextTheme(
      displayLarge: TextStyle(
        fontFamily: 'InterDisplay',
        fontSize: 54,
        height: 1.02,
        letterSpacing: -2.4,
        fontWeight: FontWeight.w700,
        color: t.ink,
      ),
      displayMedium: TextStyle(
        fontFamily: 'InterDisplay',
        fontSize: 42,
        height: 1.04,
        letterSpacing: -1.8,
        fontWeight: FontWeight.w700,
        color: t.ink,
      ),
      displaySmall: TextStyle(
        fontFamily: 'InterDisplay',
        fontSize: 34,
        height: 1.08,
        letterSpacing: -1.2,
        fontWeight: FontWeight.w700,
        color: t.ink,
      ),
      headlineLarge: TextStyle(
        fontFamily: 'InterDisplay',
        fontSize: 30,
        height: 1.1,
        letterSpacing: -0.9,
        fontWeight: FontWeight.w700,
        color: t.ink,
      ),
      headlineMedium: TextStyle(
        fontFamily: 'InterDisplay',
        fontSize: 26,
        height: 1.12,
        letterSpacing: -0.7,
        fontWeight: FontWeight.w700,
        color: t.ink,
      ),
      headlineSmall: TextStyle(
        fontFamily: 'InterDisplay',
        fontSize: 22,
        height: 1.15,
        letterSpacing: -0.4,
        fontWeight: FontWeight.w600,
        color: t.ink,
      ),
      titleLarge: TextStyle(
        fontFamily: 'InterDisplay',
        fontSize: 20,
        height: 1.2,
        letterSpacing: -0.3,
        fontWeight: FontWeight.w600,
        color: t.ink,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        height: 1.3,
        letterSpacing: -0.1,
        fontWeight: FontWeight.w600,
        color: t.ink,
      ),
      titleSmall: TextStyle(
        fontSize: 14,
        height: 1.3,
        fontWeight: FontWeight.w600,
        color: t.ink,
      ),
      bodyLarge: TextStyle(
        fontSize: 16,
        height: 1.5,
        fontWeight: FontWeight.w400,
        color: t.ink,
      ),
      bodyMedium: TextStyle(
        fontSize: 14,
        height: 1.45,
        fontWeight: FontWeight.w400,
        color: t.ink,
      ),
      bodySmall: TextStyle(
        fontSize: 12,
        height: 1.4,
        fontWeight: FontWeight.w400,
        color: t.muted,
      ),
      labelLarge: TextStyle(
        fontSize: 14,
        height: 1.2,
        fontWeight: FontWeight.w600,
        color: t.ink,
      ),
      labelMedium: TextStyle(
        fontSize: 12,
        height: 1.2,
        fontWeight: FontWeight.w600,
        color: t.muted,
      ),
      labelSmall: TextStyle(
        fontSize: 10.5,
        height: 1.2,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.3,
        color: t.muted,
      ),
    );
  }
}

class _SmoothPageTransitionsBuilder extends PageTransitionsBuilder {
  const _SmoothPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return FadeTransition(
      opacity: Tween<double>(begin: 0.0, end: 1.0).animate(curved),
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.035, 0.015),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}

class AppMotion {
  const AppMotion._();

  static const fast = Duration(milliseconds: 160);
  static const medium = Duration(milliseconds: 280);
  static const slow = Duration(milliseconds: 460);

  static Duration of(BuildContext context, Duration duration) {
    final media = MediaQuery.maybeOf(context);
    if (media?.disableAnimations ?? false) return Duration.zero;
    return duration;
  }

  static bool reduceMotion(BuildContext context) =>
      MediaQuery.maybeOf(context)?.disableAnimations ?? false;
}
