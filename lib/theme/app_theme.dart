import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Couleurs principales communes
  static const Color primaryBlue = Color(0xFF1A56DB);
  static const Color primaryTeal = Color(0xFF00BFA5);
  static const Color backgroundLight = Color(0xFFF0F4FF);
  
  static const Color textDark = Color(0xFF0F172A);
  static const Color textGrey = Color(0xFF64748B);
  static const Color textLight = Color(0xFF94A3B8);

  static const Color successGreen = Color(0xFF16A34A);
  static const Color warningOrange = Color(0xFFF59E0B);
  static const Color errorRed = Color(0xFFEF4444);

  // Couleurs spécifiques Admin
  static const Color adminSidebarBg = Color(0xFF254761);
  static const Color adminSidebarActiveBg = Color(0xFFDAE9F1);
  static const Color adminSidebarActiveText = Color(0xFF254761);
  static const Color adminSidebarInactiveText = Color(0xFF94A9BA);

  static ThemeData get lightTheme {
    return ThemeData(
      primaryColor: primaryBlue,
      scaffoldBackgroundColor: backgroundLight,
      colorScheme: const ColorScheme.light(
        primary: primaryBlue,
        secondary: primaryTeal,
        surface: Colors.white,
        error: errorRed,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: textDark,
        onError: Colors.white,
      ),
      textTheme: GoogleFonts.interTextTheme().copyWith(
        bodyLarge: GoogleFonts.inter(color: textDark),
        bodyMedium: GoogleFonts.inter(color: textDark),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: IconThemeData(color: textDark),
        titleTextStyle: TextStyle(
          color: textDark,
          fontWeight: FontWeight.w800,
          fontSize: 18,
        ),
      ),
      useMaterial3: true,
    );
  }
}
