import 'package:flutter/material.dart';

class AppThemeData {
  final Color background;
  final Color surface;
  final Color inputFill;
  final Color inputBorder;
  final Color primary;
  final Color onPrimary;
  final Color accent;
  final Color textPrimary;
  final Color textSecondary;
  final Color overlay;
  final LinearGradient highlightGradient;
  final List<BoxShadow> cardShadow;
  final List<BoxShadow> surfaceShadow;
  final BorderRadius cardRadius;
  final EdgeInsets cardPadding;

  const AppThemeData({
    required this.background,
    required this.surface,
    required this.inputFill,
    required this.inputBorder,
    required this.primary,
    required this.onPrimary,
    required this.accent,
    required this.textPrimary,
    required this.textSecondary,
    required this.overlay,
    required this.highlightGradient,
    required this.cardShadow,
    required this.surfaceShadow,
    required this.cardRadius,
    required this.cardPadding,
  });
}

class AppTheme {
  static const AppThemeData _dark = AppThemeData(
    background: Color(0xFF05070D),
    surface: Color(0xFF11131C),
    inputFill: Color(0xFF191C25),
    inputBorder: Color(0xFF262B39),
    primary: Color(0xFF0A84FF),
    onPrimary: Colors.white,
    accent: Color(0xFF2F3545),
    textPrimary: Colors.white,
    textSecondary: Color(0xFF9FA7BA),
    overlay: Color(0x6613151F),
    highlightGradient: LinearGradient(
      colors: [Color(0xFF3970FF), Color(0xFF7C4DFF)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    cardShadow: [
      BoxShadow(
        color: Color(0x33000000),
        blurRadius: 22,
        offset: Offset(0, 18),
      ),
    ],
    surfaceShadow: [
      BoxShadow(
        color: Color(0x26000000),
        blurRadius: 16,
        offset: Offset(0, 10),
      ),
    ],
    cardRadius: BorderRadius.all(Radius.circular(24)),
    cardPadding: EdgeInsets.all(22),
  );

  static const AppThemeData _light = AppThemeData(
    background: Color(0xFFF2F4FB),
    surface: Color(0xFFFFFFFF),
    inputFill: Color(0xFFF4F6FC),
    inputBorder: Color(0xFFE0E6F4),
    primary: Color(0xFF0A84FF),
    onPrimary: Colors.white,
    accent: Color(0xFFD5DDF0),
    textPrimary: Color(0xFF080B12),
    textSecondary: Color(0xFF5E6476),
    overlay: Color(0xCCFFFFFF),
    highlightGradient: LinearGradient(
      colors: [Color(0xFF6AB5FF), Color(0xFFB898FF)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    cardShadow: [
      BoxShadow(
        color: Color(0x15000000),
        blurRadius: 30,
        offset: Offset(0, 22),
      ),
    ],
    surfaceShadow: [
      BoxShadow(
        color: Color(0x0F000000),
        blurRadius: 16,
        offset: Offset(0, 8),
      ),
    ],
    cardRadius: BorderRadius.all(Radius.circular(24)),
    cardPadding: EdgeInsets.all(22),
  );

  static AppThemeData of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? _dark : _light;

  static AppThemeData _resolve(Brightness brightness) =>
      brightness == Brightness.dark ? _dark : _light;

  static ThemeData themeFor(Brightness brightness) {
    final tokens = _resolve(brightness);
    final base = brightness == Brightness.dark ? ThemeData.dark() : ThemeData.light();
    final textTheme = base.textTheme;

    return base.copyWith(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: tokens.primary,
        brightness: brightness,
        primary: tokens.primary,
        onPrimary: tokens.onPrimary,
        background: tokens.background,
        surface: tokens.surface,
      ),
      scaffoldBackgroundColor: tokens.background,
      cardColor: tokens.surface,
      textTheme: textTheme.copyWith(
        headlineLarge: textTheme.headlineLarge?.copyWith(color: tokens.textPrimary),
        headlineMedium: textTheme.headlineMedium?.copyWith(color: tokens.textPrimary),
        headlineSmall: textTheme.headlineSmall?.copyWith(color: tokens.textPrimary),
        titleLarge: textTheme.titleLarge?.copyWith(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: tokens.textPrimary,
        ),
        titleMedium: textTheme.titleMedium?.copyWith(color: tokens.textPrimary),
        bodyLarge: textTheme.bodyLarge?.copyWith(color: tokens.textPrimary),
        bodyMedium: textTheme.bodyMedium?.copyWith(color: tokens.textSecondary),
        bodySmall: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: tokens.background,
        surfaceTintColor: tokens.background,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: tokens.textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
        iconTheme: IconThemeData(color: tokens.textPrimary),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: tokens.primary,
          foregroundColor: tokens.onPrimary,
          shape: const StadiumBorder(),
          elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            fontFamily: 'SF Pro Text',
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: tokens.textPrimary,
          side: BorderSide(color: tokens.accent),
          shape: const StadiumBorder(),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: tokens.primary,
        foregroundColor: tokens.onPrimary,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(32)),
        ),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        selectedItemColor: tokens.primary,
        unselectedItemColor: tokens.textSecondary,
        backgroundColor: Colors.transparent,
        elevation: 0,
        type: BottomNavigationBarType.fixed,
        showSelectedLabels: false,
        showUnselectedLabels: false,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: tokens.inputFill,
        hintStyle: TextStyle(color: tokens.textSecondary),
        labelStyle: TextStyle(color: tokens.textSecondary),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(18)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: tokens.inputBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: tokens.primary),
        ),
      ),
    );
  }
}
