import 'package:flutter/material.dart';

class VuzaTheme {
  // Exact Reference Palette from 30686.jpg
  static const Color bgLight = Color(0xFFF7F8FC);
  static const Color bgWhite = Color(0xFFFFFFFF);
  static const Color cardSurface = Color(0xFFFCFCFF);
  static const Color inputSurface = Color(0xFFEEF0F6);

  static const Color primaryBlue = Color(0xFF0D6EFD);
  static const Color orbPeriwinkle = Color(0xFF8C8FFF);
  static const Color orbDeepViolet = Color(0xFF6B6BFF);
  static const Color orbSoftLavender = Color(0xFFD6D8FF);

  static const Color badgeOrangeStart = Color(0xFFFF7A00);
  static const Color badgeOrangeEnd = Color(0xFFFF9E2C);

  static const Color textPrimary = Color(0xFF14151A);
  static const Color textSecondary = Color(0xFF6B7082);
  static const Color borderSoft = Color(0xFFE6E8F2);

  static ThemeData get themeData => ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        scaffoldBackgroundColor: bgLight,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryBlue,
          surface: bgLight,
        ),
        fontFamily: 'Roboto',
        textTheme: const TextTheme(
          headlineLarge: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w700,
            color: textPrimary,
            letterSpacing: -0.5,
          ),
          headlineMedium: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w600,
            color: textPrimary,
            letterSpacing: -0.3,
          ),
          titleMedium: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: textPrimary,
          ),
          bodyMedium: TextStyle(
            fontSize: 14,
            color: textSecondary,
            height: 1.4,
          ),
        ),
      );

  static BoxDecoration frostedCardDecoration({double radius = 22}) {
    return BoxDecoration(
      color: bgWhite.withOpacity(0.92),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: borderSoft, width: 1),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFFAEB4DA).withOpacity(0.16),
          blurRadius: 24,
          offset: const Offset(0, 10),
        ),
      ],
    );
  }
}
