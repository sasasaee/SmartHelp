import 'package:flutter/material.dart';

/// -------------------------------------------------------
/// App Theme - Senior-Friendly Design ("Golden Hour" Palette)
/// -------------------------------------------------------
/// Eye-catching buttons, light & clean background, large touch targets,
/// and simple, uncluttered navigation.
/// -------------------------------------------------------

class AppTheme {
  // ── "Golden Hour" Palette ──
  static const Color primaryColor = Color(0xFFFFBF00); // Vibrant Amber / Golden Hour
  static const Color secondaryColor = Color(0xFFCFB53B); // Old Gold / Warm Accent
  static const Color accentMauve = Color(0xFFE0B0FF); // Mauve / Pastel Lilac
  static const Color emergencyColor = Color(0xFFE53935); // Vivid Alert Red

  // ── Backgrounds & Surfaces ──
  static const Color backgroundColor = Color(0xFFFAF9F5); // Warm, light, clean background
  static const Color cardColor = Colors.white;
  static const Color surfaceMuted = Color(0xFFF3F1EB);

  // ── Text & Content ──
  static const Color textPrimary = Color(0xFF1E1C1A); // Deep contrast charcoal
  static const Color textSecondary = Color(0xFF6E6862);
  static const Color buttonTextColor = Color(0xFF1A1500); // Crisp dark contrast on golden yellow

  // ── Theme Data ──
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryColor,
        primary: primaryColor,
        secondary: secondaryColor,
        surface: cardColor,
        brightness: Brightness.light,
      ),
      scaffoldBackgroundColor: backgroundColor,

      // Clean, light app bar with high-contrast text
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: textPrimary,
        elevation: 0,
        centerTitle: true,
        scrolledUnderElevation: 1,
        titleTextStyle: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.bold,
          color: textPrimary,
          letterSpacing: 0.2,
        ),
        iconTheme: IconThemeData(
          color: textPrimary,
          size: 26,
        ),
      ),

      // Large, senior-friendly typography
      textTheme: const TextTheme(
        headlineLarge: TextStyle(
          fontSize: 30,
          fontWeight: FontWeight.bold,
          color: textPrimary,
          letterSpacing: -0.5,
        ),
        headlineMedium: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: textPrimary,
        ),
        titleLarge: TextStyle(
          fontSize: 21,
          fontWeight: FontWeight.w700,
          color: textPrimary,
        ),
        bodyLarge: TextStyle(
          fontSize: 18,
          color: textPrimary,
          height: 1.4,
        ),
        bodyMedium: TextStyle(
          fontSize: 16,
          color: textSecondary,
          height: 1.4,
        ),
        labelLarge: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: buttonTextColor,
        ),
      ),

      // Catching elevated button theme
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: buttonTextColor,
          elevation: 3,
          shadowColor: primaryColor.withValues(alpha: 0.4),
          minimumSize: const Size(double.infinity, 62),
          textStyle: const TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.3,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 24),
        ),
      ),

      // Easy to read & large input fields
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          vertical: 20,
          horizontal: 20,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFDDD9D0), width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFDDD9D0), width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: secondaryColor, width: 2.2),
        ),
        labelStyle: const TextStyle(fontSize: 17, color: textSecondary),
        hintStyle: const TextStyle(fontSize: 16, color: Color(0xFFA59E97)),
      ),

      // Polished cards
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 2,
        shadowColor: Colors.black.withValues(alpha: 0.06),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xFFEFECE5), width: 1),
        ),
        margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      ),
    );
  }
}
