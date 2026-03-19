// app_theme.dart — MEC_INTEL Design System
// High-contrast dark theme for shop environments.
// Large text, clear hierarchy, no eye strain under fluorescent lights.

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  AppTheme._();

  // ── Brand Colors ──────────────────────────────────────────────────────────
  static const Color surface = Color(0xFF0D1117);       // Deep dark base
  static const Color surfaceVariant = Color(0xFF161B22); // Card surface
  static const Color surfaceElevated = Color(0xFF1C2128); // Elevated cards

  static const Color primary = Color(0xFFE8A020);        // Amber — mechanic's torch
  static const Color primaryDim = Color(0xFF8B5E10);
  static const Color onPrimary = Color(0xFF0D0700);

  static const Color accent = Color(0xFF58A6FF);         // Steel blue — precision
  static const Color accentDim = Color(0xFF1A3A5C);

  static const Color success = Color(0xFF3FB950);        // Go signal
  static const Color error = Color(0xFFF85149);          // Stop / spec not found
  static const Color warning = Color(0xFFD29922);

  static const Color textPrimary = Color(0xFFE6EDF3);
  static const Color textSecondary = Color(0xFF7D8590);
  static const Color textMuted = Color(0xFF484F58);

  static const Color border = Color(0xFF30363D);
  static const Color divider = Color(0xFF21262D);

  // ── Typography — JetBrains Mono for specs, Outfit for UI ─────────────────
  static TextTheme get _textTheme => TextTheme(
        displayLarge: GoogleFonts.outfit(
            fontSize: 32, fontWeight: FontWeight.w700, color: textPrimary),
        displayMedium: GoogleFonts.outfit(
            fontSize: 26, fontWeight: FontWeight.w600, color: textPrimary),
        displaySmall: GoogleFonts.outfit(
            fontSize: 22, fontWeight: FontWeight.w600, color: textPrimary),
        headlineLarge: GoogleFonts.outfit(
            fontSize: 20, fontWeight: FontWeight.w600, color: textPrimary),
        headlineMedium: GoogleFonts.outfit(
            fontSize: 18, fontWeight: FontWeight.w500, color: textPrimary),
        headlineSmall: GoogleFonts.outfit(
            fontSize: 16, fontWeight: FontWeight.w500, color: textPrimary),
        titleLarge: GoogleFonts.outfit(
            fontSize: 16, fontWeight: FontWeight.w600, color: textPrimary),
        titleMedium: GoogleFonts.outfit(
            fontSize: 14, fontWeight: FontWeight.w500, color: textPrimary),
        titleSmall: GoogleFonts.outfit(
            fontSize: 13, fontWeight: FontWeight.w500, color: textSecondary),
        bodyLarge: GoogleFonts.outfit(
            fontSize: 15, fontWeight: FontWeight.w400, color: textPrimary),
        bodyMedium: GoogleFonts.outfit(
            fontSize: 14, fontWeight: FontWeight.w400, color: textPrimary),
        bodySmall: GoogleFonts.outfit(
            fontSize: 12, fontWeight: FontWeight.w400, color: textSecondary),
        labelLarge: GoogleFonts.outfit(
            fontSize: 14, fontWeight: FontWeight.w600, color: textPrimary),
        labelMedium: GoogleFonts.outfit(
            fontSize: 12, fontWeight: FontWeight.w500, color: textPrimary),
        labelSmall: GoogleFonts.outfit(
            fontSize: 11, fontWeight: FontWeight.w400, color: textSecondary),
      );

  // ── Main ThemeData ─────────────────────────────────────────────────────────
  static ThemeData get dark => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: const ColorScheme.dark(
          surface: surface,
          surfaceContainerHighest: surfaceVariant,
          primary: primary,
          onPrimary: onPrimary,
          secondary: accent,
          onSecondary: Color(0xFFE6EDF3),
          error: error,
          onError: Color(0xFFFFFFFF),
        ),
        scaffoldBackgroundColor: surface,
        textTheme: _textTheme,
        appBarTheme: AppBarTheme(
          backgroundColor: surfaceVariant,
          elevation: 0,
          centerTitle: false,
          iconTheme: const IconThemeData(color: textPrimary),
          titleTextStyle: GoogleFonts.outfit(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: textPrimary,
            letterSpacing: 0.5,
          ),
          surfaceTintColor: Colors.transparent,
        ),
        cardTheme: CardThemeData(
          color: surfaceVariant,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: border, width: 1),
          ),
          margin: EdgeInsets.zero,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: surfaceElevated,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: primary, width: 2),
          ),
          hintStyle: GoogleFonts.outfit(color: textMuted, fontSize: 14),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: primary,
            foregroundColor: onPrimary,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            textStyle: GoogleFonts.outfit(
                fontSize: 15, fontWeight: FontWeight.w700),
          ),
        ),
        dividerTheme: const DividerThemeData(
          color: divider,
          thickness: 1,
          space: 1,
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: surfaceVariant,
          indicatorColor: primaryDim,
          labelTextStyle: WidgetStateProperty.all(
            GoogleFonts.outfit(fontSize: 11, fontWeight: FontWeight.w600),
          ),
        ),
      );

  // ── Spec Text Style — JetBrains Mono for torque/clearance values ──────────
  static TextStyle get specStyle => GoogleFonts.jetBrainsMono(
        fontSize: 15,
        fontWeight: FontWeight.w500,
        color: primary,
        letterSpacing: 0.5,
      );

  static TextStyle get specLargeStyle => GoogleFonts.jetBrainsMono(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: primary,
        letterSpacing: 1.0,
      );

  static TextStyle get pageRefStyle => GoogleFonts.jetBrainsMono(
        fontSize: 11,
        color: textSecondary,
        letterSpacing: 0.3,
      );
}
