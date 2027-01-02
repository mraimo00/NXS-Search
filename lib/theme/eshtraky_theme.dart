import 'package:flutter/material.dart';

class EshtrakyTheme {
  static const Color bgVoid = Color(0xFF070707);
  static const Color surfaceCard = Color(0xFF111111);
  static const Color surfaceElevated = Color(0xFF1A1A1A);
  static const Color borderHairline = Color(0xFF2B2B2B);
  static const Color inkPrimary = Color(0xFFF5F5F5);
  static const Color inkMuted = Color(0xFF9E9E9E);
  static const Color accentInverse = Color(0xFFFFFFFF);

  static ThemeData get darkMono => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: bgVoid,
        fontFamily: 'Cairo',
        colorScheme: const ColorScheme.dark(
          primary: accentInverse,
          onPrimary: bgVoid,
          surface: surfaceCard,
          onSurface: inkPrimary,
          outline: borderHairline,
        ),
        cardTheme: CardThemeData(
          color: surfaceCard,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: borderHairline),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: surfaceElevated,
          hintStyle: const TextStyle(color: inkMuted),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: borderHairline),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: borderHairline),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: accentInverse, width: 1.4),
          ),
        ),
      );
}
