import 'package:flutter/material.dart';

/// Centralized theme for the app to keep colors consistent.
class AppTheme {
  // Core palette inspired by the dark card UI reference.
  static const Color background = Color(0xFF0F1114);
  static const Color surface = Color(0xFF1B1E23);
  static const Color accent = Color(0xFF2E3340);
  static const Color textPrimary = Colors.white;
  static const Color textSecondary = Colors.white70;
  static const TextStyle cardTitle = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w700,
    color: textPrimary,
    fontFamily: 'Poppins',
  );
  static const TextStyle cardSubtitle = TextStyle(
    fontSize: 12,
    color: textSecondary,
    fontFamily: 'Poppins',
  );
  static const TextStyle cardMeta = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: textSecondary,
    fontFamily: 'Poppins',
  );
  static const EdgeInsets cardPadding = EdgeInsets.all(16);
  static const BorderRadius cardRadius = BorderRadius.all(Radius.circular(18));
  static const List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Colors.black54,
      blurRadius: 18,
      offset: Offset(0, 10),
    ),
  ];

  static ThemeData get theme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: accent,
        brightness: Brightness.dark,
        primary: accent,
        background: background,
        surface: surface,
      ),
      scaffoldBackgroundColor: background,
      cardColor: surface,
      textTheme: ThemeData.dark().textTheme
          .apply(fontFamily: 'Poppins')
          .copyWith(
            titleLarge: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: textPrimary,
            ),
            bodyLarge: const TextStyle(fontSize: 16, color: textPrimary),
            bodySmall: const TextStyle(fontSize: 14, color: textSecondary),
          ),
      appBarTheme: const AppBarTheme(
        backgroundColor: background,
        surfaceTintColor: background,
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
          backgroundColor: accent,
          foregroundColor: textPrimary,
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
          side: const BorderSide(color: accent),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: Color(0xFF0A84FF),
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(28)),
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        selectedItemColor: Colors.white,
        unselectedItemColor: Colors.white60,
        backgroundColor: background,
        elevation: 0,
        type: BottomNavigationBarType.fixed,
        showSelectedLabels: false,
        showUnselectedLabels: false,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: accent,
        hintStyle: const TextStyle(color: textSecondary),
        labelStyle: const TextStyle(color: textSecondary),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: accent),
        ),
      ),
    );
  }
}
