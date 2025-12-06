import 'package:flutter/material.dart';

/// Centralized theme for the app with light/dark palettes tied to system
/// preference.
class AppTheme {
  static _AppPalette _palette = _AppPalette.dark();

  static Color get background => _palette.background;
  static Color get surface => _palette.surface;
  static Color get accent => _palette.accent;
  static Color get textPrimary => _palette.textPrimary;
  static Color get textSecondary => _palette.textSecondary;
  static EdgeInsets get cardPadding => const EdgeInsets.all(16);
  static BorderRadius get cardRadius =>
      const BorderRadius.all(Radius.circular(18));
  static List<BoxShadow> get cardShadow => _palette.isDark
      ? [
          BoxShadow(
            color: _palette.shadow,
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ]
      : [
          BoxShadow(
            color: _palette.shadow,
            blurRadius: 24,
            spreadRadius: -6,
            offset: const Offset(0, 14),
          ),
          BoxShadow(
            color: Colors.white.withOpacity(0.7),
            blurRadius: 10,
            offset: const Offset(-2, -2),
          ),
        ];

  static TextStyle get cardTitle => TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: textPrimary,
        fontFamily: 'Poppins',
      );

  static TextStyle get cardSubtitle => TextStyle(
        fontSize: 12,
        color: textSecondary,
        fontFamily: 'Poppins',
      );

  static TextStyle get cardMeta => TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: textSecondary,
        fontFamily: 'Poppins',
      );

  static ThemeData themeFor(Brightness brightness) {
    _palette =
        brightness == Brightness.dark ? _AppPalette.dark() : _AppPalette.light();

    final baseTextTheme = (brightness == Brightness.dark
            ? ThemeData.dark()
            : ThemeData.light())
        .textTheme
        .apply(fontFamily: 'Poppins');

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: ColorScheme.fromSeed(
        seedColor: _palette.primary,
        brightness: brightness,
        primary: _palette.primary,
        background: _palette.background,
        surface: _palette.surface,
      ),
      scaffoldBackgroundColor: _palette.background,
      cardColor: _palette.surface,
      textTheme: baseTextTheme.copyWith(
        titleLarge: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: textPrimary,
        ),
        bodyLarge: TextStyle(fontSize: 16, color: textPrimary),
        bodySmall: TextStyle(fontSize: 14, color: textSecondary),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: _palette.background,
        surfaceTintColor: _palette.background,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          fontFamily: 'Poppins',
        ),
        iconTheme: IconThemeData(color: textPrimary),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: _palette.primary,
          foregroundColor: _palette.onPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          elevation: 0,
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            fontFamily: 'Poppins',
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textPrimary,
          side: BorderSide(color: _palette.primary),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: _palette.primary,
        foregroundColor: _palette.onPrimary,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(28)),
        ),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        selectedItemColor: _palette.onPrimary,
        unselectedItemColor: _palette.onPrimary.withOpacity(0.6),
        backgroundColor: _palette.background,
        elevation: 0,
        type: BottomNavigationBarType.fixed,
        showSelectedLabels: false,
        showUnselectedLabels: false,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: _palette.inputFill,
        hintStyle: TextStyle(color: _palette.textSecondary),
        labelStyle: TextStyle(color: _palette.textSecondary),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: _palette.inputBorder),
        ),
      ),
    );
  }
}

class _AppPalette {
  final Color background;
  final Color surface;
  final Color inputFill;
  final Color inputBorder;
  final Color primary;
  final Color onPrimary;
  final Color accent;
  final Color textPrimary;
  final Color textSecondary;
  final Color shadow;
  final bool isDark;

  const _AppPalette({
    required this.background,
    required this.surface,
    required this.inputFill,
    required this.inputBorder,
    required this.primary,
    required this.onPrimary,
    required this.accent,
    required this.textPrimary,
    required this.textSecondary,
    required this.shadow,
    required this.isDark,
  });

  factory _AppPalette.dark() {
    return const _AppPalette(
      background: Color(0xFF0F1114),
      surface: Color(0xFF1B1E23),
      inputFill: Color(0xFF2E3340),
      inputBorder: Color(0xFF2E3340),
      primary: Color(0xFF0A84FF),
      onPrimary: Colors.white,
      accent: Color(0xFF2E3340),
      textPrimary: Colors.white,
      textSecondary: Colors.white70,
      shadow: Colors.black54,
      isDark: true,
    );
  }

  factory _AppPalette.light() {
    return const _AppPalette(
      background: Color(0xFFF9FBFF),
      surface: Color(0xFFF3F6FD),
      inputFill: Color(0xFFE9EEF9),
      inputBorder: Color(0xFFD6DEEF),
      primary: Color(0xFF0A84FF),
      onPrimary: Colors.white,
      accent: Color(0xFFCBD6EE),
      textPrimary: Color(0xFF0C1424),
      textSecondary: Color(0xFF5C6375),
      shadow: Color(0x14000000),
      isDark: false,
    );
  }
}
