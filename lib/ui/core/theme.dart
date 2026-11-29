import 'package:flutter/material.dart';

/// Light Retro Computer Pixel Theme for Memento
/// Preserves the exact archival palette (#0A2947, #F3E4C9, #D3D4C0, #8B5E3C + Black & Grey)
/// inspired by classic 1980s/90s beige-cream computer workstations.
class MementoTheme {
  // Core Archival Palette (unchanged)
  static const Color navy = Color(0xFF0A2947); // Deep Archival Navy
  static const Color parchment = Color(0xFFF3E4C9); // Warm Parchment Cream
  static const Color sage = Color(0xFFD3D4C0); // Muted Sage Paper
  static const Color leather = Color(0xFF8B5E3C); // Leather Brown

  // Black & Grey Neutrals
  static const Color ink = Color(0xFF111315); // Crisp Retro Black Ink & Borders
  static const Color greyDark = Color(0xFF4A4F57); // Dark Grey Secondary Text
  static const Color greyMid = Color(0xFF7B8088); // Neutral Grey Muted Text
  static const Color greyLight = Color(0xFFE5E6DA); // Subtle Light Grey-Sage

  // Semantic Surface & Text Roles (Light Retro Computer Mode)
  static const Color bg = parchment; // #F3E4C9 warm retro computer desktop
  static const Color surface = Color(0xFFF9F1E2); // Bright paper window body
  static const Color surfaceAlt = sage; // #D3D4C0 classic retro panel fill
  static const Color insetBg = Color(0xFFFFFFFF); // Crisp white-cream input box
  static const Color border = ink; // 2px solid black pixel outline
  static const Color shadow = ink; // Hard 3px offset pixel shadow
  static const Color textPrimary = ink;
  static const Color textSecondary = navy;
  static const Color textMuted = greyDark;

  // Compatibility aliases mapped cleanly to light palette
  static const Color amber = leather;
  static const Color emerald = navy;
  static const Color sky = navy;
  static const Color rose = Color(0xFF9E3A2B);

  static const String monoFont = 'Courier';

  static const List<BoxShadow> hardShadow = [
    BoxShadow(
      color: shadow,
      offset: Offset(3, 3),
      blurRadius: 0,
      spreadRadius: 0,
    ),
  ];

  static ThemeData light() {
    final base = ThemeData.light(useMaterial3: true);
    final textTheme = base.textTheme.apply(
      fontFamily: monoFont,
      bodyColor: ink,
      displayColor: ink,
    );

    return base.copyWith(
      scaffoldBackgroundColor: bg,
      textTheme: textTheme,
      colorScheme: const ColorScheme.light(
        primary: leather,
        onPrimary: parchment,
        secondary: navy,
        onSecondary: parchment,
        tertiary: sage,
        surface: surface,
        onSurface: ink,
        error: rose,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: navy,
        foregroundColor: parchment,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        shape: Border(
          bottom: BorderSide(color: ink, width: 2),
        ),
      ),
      cardTheme: const CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: ink, width: 2),
        ),
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: surface,
        insetPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: ink, width: 2),
        ),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        fillColor: insetBg,
        isDense: true,
        contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        hintStyle: TextStyle(
          color: greyMid,
          fontSize: 12,
          fontFamily: monoFont,
        ),
        labelStyle: TextStyle(
          color: navy,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.9,
          fontFamily: monoFont,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: ink, width: 2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: ink, width: 2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: leather, width: 2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: leather,
          foregroundColor: parchment,
          elevation: 0,
          textStyle: const TextStyle(
            fontFamily: monoFont,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
          ),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.zero,
            side: BorderSide(color: ink, width: 2),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: sage,
          foregroundColor: ink,
          textStyle: const TextStyle(
            fontFamily: monoFont,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
          ),
          side: const BorderSide(color: ink, width: 2),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.zero,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: navy,
          textStyle: const TextStyle(
            fontFamily: monoFont,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
          ),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.zero,
          ),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          shape: const WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.zero),
          ),
          side: const WidgetStatePropertyAll(
            BorderSide(color: ink, width: 2),
          ),
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected) ? navy : surface,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) =>
                states.contains(WidgetState.selected) ? parchment : ink,
          ),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(
              fontFamily: monoFont,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: leather,
        foregroundColor: parchment,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: ink, width: 2),
        ),
      ),
      dividerTheme: const DividerThemeData(color: ink, thickness: 2),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: sage,
        selectedColor: navy,
        checkmarkColor: parchment,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
        ),
        side: const BorderSide(color: ink, width: 2),
        labelStyle: const TextStyle(
          fontFamily: monoFont,
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: ink,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: sage,
        indicatorColor: navy,
        indicatorShape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: ink, width: 2),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected) ? parchment : ink,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontFamily: monoFont,
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
            color: states.contains(WidgetState.selected) ? navy : greyDark,
          ),
        ),
      ),
    );
  }
}
