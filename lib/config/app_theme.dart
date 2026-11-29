import 'package:flutter/material.dart';

/// -------------------------------------------------------
/// App Theme - SmartHelp Design Tokens (from Figma Make)
/// -------------------------------------------------------

class AppTheme {
  // ── Core Brand & Surface Tokens ──
  static const Color teal = Color(0xFF087F8C);
  static const Color tealDark = Color(0xFF05646E);
  static const Color mint = Color(0xFFDDF5EF);
  static const Color mintSoft = Color(0xFFEFF8F5);
  static const Color mintGlow = Color(0xFFC8E8DF);
  static const Color ink = Color(0xFF172B3A);
  static const Color muted = Color(0xFF718188);
  static const Color paper = Color(0xFFF8FAF9);
  static const Color coral = Color(0xFFF06464);
  static const Color coralDark = Color(0xFFD64D4D);
  static const Color line = Color(0xFFE5ECE9);
  static const Color inputBorder = Color(0xFFDFE7E4);
  static const Color fieldLabel = Color(0xFF41545F);
  static const Color segmentedBg = Color(0xFFEEF2F0);
  static const Color stageBg = Color(0xFF0D3035);

  // ── Category Tone Tokens ──
  static const Color blueSoft = Color(0xFFE3EEF8);
  static const Color blueInk = Color(0xFF467AA3);
  static const Color sandSoft = Color(0xFFF7EAD5);
  static const Color sandInk = Color(0xFFA87937);
  static const Color lavenderSoft = Color(0xFFECE9F7);
  static const Color lavenderInk = Color(0xFF715C9F);
  static const Color volunteerAccent = Color(0xFF5A6FA8);
  static const Color volunteerSoft = Color(0xFFECEDFA);

  // ── Status Badge Tokens ──
  static const Color pendingBg = Color(0xFFFFF1D8);
  static const Color pendingText = Color(0xFFA36C20);
  static const Color acceptedBg = mint;
  static const Color acceptedText = Color(0xFF116F78);
  static const Color completedBg = Color(0xFFE5F4E7);
  static const Color completedText = Color(0xFF3E7A4F);
  static const Color cancelledBg = Color(0xFFF2E9E9);
  static const Color cancelledText = Color(0xFF8B6666);

  // ── Backwards-Compatible Aliases ──
  static const Color primaryColor = teal;
  static const Color secondaryColor = tealDark;
  static const Color accentMauve = lavenderSoft;
  static const Color emergencyColor = coral;
  static const Color backgroundColor = paper;
  static const Color cardColor = Colors.white;
  static const Color surfaceMuted = segmentedBg;
  static const Color textPrimary = ink;
  static const Color textSecondary = muted;
  static const Color buttonTextColor = Colors.white;

  // ── Shadows ──
  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: ink.withValues(alpha: 0.045),
          blurRadius: 18,
          offset: const Offset(0, 6),
        ),
      ];

  static List<BoxShadow> get elevatedShadow => [
        BoxShadow(
          color: ink.withValues(alpha: 0.09),
          blurRadius: 35,
          offset: const Offset(0, 14),
        ),
      ];

  static List<BoxShadow> get tealButtonShadow => [
        BoxShadow(
          color: teal.withValues(alpha: 0.22),
          blurRadius: 20,
          offset: const Offset(0, 9),
        ),
      ];

  static List<BoxShadow> get coralButtonShadow => [
        BoxShadow(
          color: coral.withValues(alpha: 0.24),
          blurRadius: 20,
          offset: const Offset(0, 9),
        ),
      ];

  static List<BoxShadow> get navShadow => [
        BoxShadow(
          color: ink.withValues(alpha: 0.14),
          blurRadius: 30,
          offset: const Offset(0, 10),
        ),
      ];

  // ── Typography Helpers ──
  static const String bodyFont = 'DM Sans';
  static const String displayFont = 'Plus Jakarta Sans';

  static TextStyle display({
    double size = 24,
    FontWeight weight = FontWeight.w800,
    Color color = ink,
    double? height,
    double? letterSpacing,
  }) {
    return TextStyle(
      fontFamily: displayFont,
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
    );
  }

  static TextStyle body({
    double size = 14,
    FontWeight weight = FontWeight.w400,
    Color color = ink,
    double? height,
    double? letterSpacing,
  }) {
    return TextStyle(
      fontFamily: bodyFont,
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
    );
  }

  static TextStyle eyebrowStyle({Color color = teal}) {
    return TextStyle(
      fontFamily: bodyFont,
      fontSize: 11,
      fontWeight: FontWeight.w800,
      color: color,
      letterSpacing: 1.2,
    );
  }

  // ── ThemeData ──
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      fontFamily: bodyFont,
      colorScheme: ColorScheme.fromSeed(
        seedColor: teal,
        primary: teal,
        secondary: tealDark,
        error: coral,
        surface: Colors.white,
        brightness: Brightness.light,
      ),
      scaffoldBackgroundColor: paper,
      appBarTheme: AppBarTheme(
        backgroundColor: paper,
        foregroundColor: ink,
        elevation: 0,
        centerTitle: false,
        scrolledUnderElevation: 0,
        titleTextStyle: display(size: 18, weight: FontWeight.w700),
        iconTheme: const IconThemeData(color: ink, size: 22),
      ),
      textTheme: TextTheme(
        headlineLarge: display(size: 32, weight: FontWeight.w800, letterSpacing: -1.0),
        headlineMedium: display(size: 24, weight: FontWeight.w800, letterSpacing: -0.5),
        titleLarge: display(size: 18, weight: FontWeight.w700),
        titleMedium: display(size: 15, weight: FontWeight.w700),
        bodyLarge: body(size: 15, color: ink, height: 1.45),
        bodyMedium: body(size: 14, color: muted, height: 1.45),
        labelLarge: body(size: 15, weight: FontWeight.w700, color: Colors.white),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: teal,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(double.infinity, 54),
          textStyle: body(size: 15, weight: FontWeight.w700, color: Colors.white),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          vertical: 15,
          horizontal: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: inputBorder, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: inputBorder, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: teal, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: coral, width: 1.4),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: coral, width: 1.8),
        ),
        labelStyle: body(size: 13, weight: FontWeight.w600, color: fieldLabel),
        hintStyle: body(size: 14, color: muted.withValues(alpha: 0.7)),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: line, width: 1),
        ),
        margin: EdgeInsets.zero,
      ),
    );
  }
}
