import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static const primaryColor = Color(0xFF064E3B);
  static const darkPrimaryColor = Color(0xFF10B981);
  static const goldColor = Color(0xFFB45309);
  static const darkGoldColor = Color(0xFFF59E0B);
  static const backgroundLight = Color(0xFFF9FAFB);
  static const backgroundDark = Color(0xFF000000); // OLED Optimized
  static const surfaceDark = Color(0xFF111827);

  static ThemeData materialLight() {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryColor,
        primary: primaryColor,
        secondary: goldColor,
        surface: backgroundLight,
        onSurface: const Color(0xFF111827),
      ),
      textTheme: GoogleFonts.jostTextTheme(),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: primaryColor,
        elevation: 0,
        titleTextStyle: GoogleFonts.bodoniModa(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: primaryColor,
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
    );
  }

  static ThemeData materialDark() {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        brightness: Brightness.dark,
        seedColor: darkPrimaryColor,
        primary: darkPrimaryColor,
        secondary: darkGoldColor,
        surface: surfaceDark,
        onSurface: Colors.white,
      ),
      scaffoldBackgroundColor: backgroundDark,
      textTheme: GoogleFonts.jostTextTheme(ThemeData.dark().textTheme),
      appBarTheme: AppBarTheme(
        backgroundColor: backgroundDark,
        foregroundColor: Colors.white,
        elevation: 0,
        titleTextStyle: GoogleFonts.bodoniModa(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
      cardTheme: CardThemeData(
        color: surfaceDark,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
    );
  }

  static CupertinoThemeData cupertinoLight() {
    return CupertinoThemeData(
      brightness: Brightness.light,
      primaryColor: primaryColor,
      primaryContrastingColor: Colors.white,
      scaffoldBackgroundColor: backgroundLight,
      barBackgroundColor: Colors.white.withValues(alpha: 0.9),
      textTheme: CupertinoTextThemeData(
        textStyle: GoogleFonts.jost(color: const Color(0xFF111827)),
        navTitleTextStyle: GoogleFonts.bodoniModa(
          fontWeight: FontWeight.bold,
          color: const Color(0xFF111827),
        ),
      ),
    );
  }

  static CupertinoThemeData cupertinoDark() {
    return CupertinoThemeData(
      brightness: Brightness.dark,
      primaryColor: darkPrimaryColor,
      primaryContrastingColor: Colors.black,
      scaffoldBackgroundColor: backgroundDark,
      barBackgroundColor: backgroundDark.withValues(alpha: 0.9),
      textTheme: CupertinoTextThemeData(
        textStyle: GoogleFonts.jost(color: Colors.white),
        navTitleTextStyle: GoogleFonts.bodoniModa(
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    );
  }
}
