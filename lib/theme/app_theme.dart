import 'package:flutter/material.dart';

class AppTheme {
  static const Color primaryBlue   = Color(0xFF1A56DB);
  static const Color teal          = Color(0xFF00BFA5);
  static const Color darkBg        = Color(0xFF0F172A);
  static const Color darkSurface   = Color(0xFF1E293B);
  static const Color darkSurface2  = Color(0xFF263348);
  static const Color darkBorder    = Color(0xFF334155);
  static const Color darkTextPrim  = Color(0xFFF1F5F9);
  static const Color darkTextSec   = Color(0xFF94A3B8);
  static const Color lightBg       = Color(0xFFF8FAFF);
  static const Color lightSurface  = Color(0xFFFFFFFF);
  static const Color lightTextPrim = Color(0xFF0F172A);
  static const Color lightTextSec  = Color(0xFF64748B);

  static ThemeData get lightTheme => ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    primaryColor: primaryBlue,
    scaffoldBackgroundColor: lightBg,
    colorScheme: const ColorScheme.light(
      primary: primaryBlue,
      secondary: teal,
      surface: lightSurface,
      onPrimary: Colors.white,
      onSecondary: Colors.white,
      onSurface: lightTextPrim,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: lightTextPrim,
      elevation: 0,
      centerTitle: true,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFFF5F7FA),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: primaryBlue, width: 1.5),
      ),
      hintStyle: const TextStyle(color: lightTextSec, fontSize: 13),
    ),
    dividerColor: const Color(0xFFE2E8F0),
    iconTheme: const IconThemeData(color: lightTextPrim),
  );

  static ThemeData get darkTheme => ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    primaryColor: primaryBlue,
    scaffoldBackgroundColor: darkBg,
    colorScheme: const ColorScheme.dark(
      primary: primaryBlue,
      secondary: teal,
      surface: darkSurface,
      onPrimary: Colors.white,
      onSecondary: Colors.white,
      onSurface: darkTextPrim,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: darkSurface,
      foregroundColor: darkTextPrim,
      elevation: 0,
      centerTitle: true,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: darkSurface2,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: darkBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: darkBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: primaryBlue, width: 1.5),
      ),
      hintStyle: const TextStyle(color: darkTextSec, fontSize: 13),
    ),
    dividerColor: darkBorder,
    iconTheme: const IconThemeData(color: darkTextPrim),
  );

  // ── Helpers couleurs adaptatives ────────────────────────
  static Color cardColor(bool isDark)     => isDark ? darkSurface  : lightSurface;
  static Color bgColor(bool isDark)       => isDark ? darkBg       : lightBg;
  static Color textPrimary(bool isDark)   => isDark ? darkTextPrim : lightTextPrim;
  static Color textSecondary(bool isDark) => isDark ? darkTextSec  : lightTextSec;
  static Color borderColor(bool isDark)   => isDark ? darkBorder   : const Color(0xFFE2E8F0);
  static Color inputFill(bool isDark)     => isDark ? darkSurface2 : const Color(0xFFF5F7FA);
  static Color sectionBg(bool isDark)     => isDark ? darkSurface2 : const Color(0xFFF5F7FA);
}
