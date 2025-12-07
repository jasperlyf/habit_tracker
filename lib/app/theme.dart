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
    background: Color(0xFF0F1114),
    surface: Color(0xFF1B1E23),
    inputFill: Color(0xFF2E3340),
    inputBorder: Color(0xFF2E3340),
    primary: Color(0xFF0A84FF),
    onPrimary: Colors.white,
    accent: Color(0xFF2E3340),
    textPrimary: Colors.white,
    textSecondary: Color(0xFFB4BCCF),
    overlay: Color(0xBF161A1F),
    highlightGradient: LinearGradient(
      colors: [Color(0xFF5561EB), Color(0xFF7F6AF7)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    cardShadow: [
      BoxShadow(
        color: Color(0x66000000),
        blurRadius: 26,
        offset: Offset(0, 16),
      ),
    ],
    surfaceShadow: [
      BoxShadow(
        color: Color(0x40000000),
        blurRadius: 18,
        offset: Offset(0, 12),
      ),
    ],
    cardRadius: BorderRadius.all(Radius.circular(20)),
    cardPadding: EdgeInsets.all(20),
  );

  static const AppThemeData _light = AppThemeData(
    background: Color(0xFFF9FBFF),
    surface: Color(0xFFF3F6FD),
    inputFill: Color(0xFFE9EEF9),
    inputBorder: Color(0xFFD6DEEF),
    primary: Color(0xFF0A84FF),
    onPrimary: Colors.white,
    accent: Color(0xFFCBD6EE),
    textPrimary: Color(0xFF0C1424),
    textSecondary: Color(0xFF5C6375),
    overlay: Color(0xBFFFFFFF),
    highlightGradient: LinearGradient(
      colors: [Color(0xFF7AB6FF), Color(0xFF9E8CFF)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    cardShadow: [
      BoxShadow(
        color: Color(0x1A000000),
        blurRadius: 24,
        offset: Offset(0, 12),
      ),
    ],
    surfaceShadow: [
      BoxShadow(
        color: Color(0x14000000),
        blurRadius: 12,
        offset: Offset(0, 8),
      ),
    ],
    cardRadius: BorderRadius.all(Radius.circular(20)),
    cardPadding: EdgeInsets.all(20),
  );

  static AppThemeData of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? _dark : _light;

  static AppThemeData _resolve(Brightness brightness) =>
      brightness == Brightness.dark ? _dark : _light;

  static ThemeData themeFor(Brightness brightness) {
    final tokens = _resolve(brightness);
    final base = brightness == Brightness.dark ? ThemeData.dark() : ThemeData.light();
    final textTheme = base.textTheme.apply(fontFamily: 'Poppins');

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
        titleLarge: textTheme.titleLarge?.copyWith(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: tokens.textPrimary,
        ),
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
          fontSize: 18,
          fontWeight: FontWeight.w700,
          fontFamily: 'Poppins',
        ),
        iconTheme: IconThemeData(color: tokens.textPrimary),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: tokens.primary,
          foregroundColor: tokens.onPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            fontFamily: 'Poppins',
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: tokens.textPrimary,
          side: BorderSide(color: tokens.accent),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: tokens.primary,
        foregroundColor: tokens.onPrimary,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(28)),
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
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: tokens.inputBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: tokens.primary),
        ),
      ),
    );
  }
}
