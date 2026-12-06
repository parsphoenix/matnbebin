import 'package:flutter/material.dart';

/// Semantic color tokens for Matnbebin's minimal Dark & Light themes.
class MatnbebinColors {
  MatnbebinColors._();

  static const Color orangeAccent = Color(0xFFFF6D00);
  static const Color orangeSoft = Color(0xFFFF8C38);

  // Dark palette (Default)
  static const Color darkBg = Color(0xFF0E1015);
  static const Color darkSurface = Color(0xFF161922);
  static const Color darkSurfaceElevated = Color(0xFF1D222D);
  static const Color darkBorder = Color(0xFF282E3D);
  static const Color darkTextPrimary = Color(0xFFF3F5F8);
  static const Color darkTextSecondary = Color(0xFF9AA4B4);

  // Light palette
  static const Color lightBg = Color(0xFFF4F6F9);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceElevated = Color(0xFFECEFF4);
  static const Color lightBorder = Color(0xFFD5DCE6);
  static const Color lightTextPrimary = Color(0xFF141821);
  static const Color lightTextSecondary = Color(0xFF5A6577);

  // Status colors (Ready, Processing/Warning, Error)
  static const Color statusReady = Color(0xFF22C55E);
  static const Color statusProcessing = Color(0xFFFF8A00);
  static const Color statusError = Color(0xFFEF4444);
}

/// Builds Matnbebin's crisp, low-radius (2–4px), shadow-free Material 3 themes.
class MatnbebinTheme {
  MatnbebinTheme._();

  static const double cardRadius = 4.0;
  static const double controlRadius = 3.0;

  static ThemeData dark() {
    const scheme = ColorScheme.dark(
      primary: MatnbebinColors.orangeAccent,
      onPrimary: Color(0xFF0E1015),
      secondary: MatnbebinColors.orangeSoft,
      onSecondary: Color(0xFF0E1015),
      surface: MatnbebinColors.darkSurface,
      onSurface: MatnbebinColors.darkTextPrimary,
      surfaceContainerHighest: MatnbebinColors.darkSurfaceElevated,
      outline: MatnbebinColors.darkBorder,
      error: MatnbebinColors.statusError,
    );

    return _baseTheme(
      scheme: scheme,
      scaffoldBg: MatnbebinColors.darkBg,
      surfaceBg: MatnbebinColors.darkSurface,
      borderColor: MatnbebinColors.darkBorder,
      primaryText: MatnbebinColors.darkTextPrimary,
      secondaryText: MatnbebinColors.darkTextSecondary,
    );
  }

  static ThemeData light() {
    const scheme = ColorScheme.light(
      primary: MatnbebinColors.orangeAccent,
      onPrimary: Colors.white,
      secondary: MatnbebinColors.orangeSoft,
      onSecondary: Colors.white,
      surface: MatnbebinColors.lightSurface,
      onSurface: MatnbebinColors.lightTextPrimary,
      surfaceContainerHighest: MatnbebinColors.lightSurfaceElevated,
      outline: MatnbebinColors.lightBorder,
      error: MatnbebinColors.statusError,
    );

    return _baseTheme(
      scheme: scheme,
      scaffoldBg: MatnbebinColors.lightBg,
      surfaceBg: MatnbebinColors.lightSurface,
      borderColor: MatnbebinColors.lightBorder,
      primaryText: MatnbebinColors.lightTextPrimary,
      secondaryText: MatnbebinColors.lightTextSecondary,
    );
  }

  static ThemeData _baseTheme({
    required ColorScheme scheme,
    required Color scaffoldBg,
    required Color surfaceBg,
    required Color borderColor,
    required Color primaryText,
    required Color secondaryText,
  }) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(cardRadius),
    );
    final controlShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(controlRadius),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffoldBg,
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBg,
        foregroundColor: primaryText,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: primaryText,
          fontSize: 18,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.2,
        ),
        shape: Border(bottom: BorderSide(color: borderColor, width: 1)),
      ),
      cardTheme: CardThemeData(
        color: surfaceBg,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          side: BorderSide(color: borderColor, width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: MatnbebinColors.orangeAccent,
          foregroundColor: scheme.onPrimary,
          shape: controlShape,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          elevation: 0,
          foregroundColor: primaryText,
          side: BorderSide(color: borderColor, width: 1),
          shape: controlShape,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          shape: controlShape,
          foregroundColor: MatnbebinColors.orangeAccent,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scaffoldBg,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          borderSide: BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          borderSide: BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          borderSide: const BorderSide(
            color: MatnbebinColors.orangeAccent,
            width: 1.5,
          ),
        ),
      ),
      dividerTheme: DividerThemeData(color: borderColor, thickness: 1, space: 1),
      dialogTheme: DialogThemeData(
        backgroundColor: surfaceBg,
        elevation: 0,
        shape: shape,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: surfaceBg,
        contentTextStyle: TextStyle(color: primaryText),
        shape: shape,
        behavior: SnackBarBehavior.floating,
      ),
      textTheme: TextTheme(
        headlineSmall: TextStyle(
          color: primaryText,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
        titleMedium: TextStyle(
          color: primaryText,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
        bodyMedium: TextStyle(
          color: primaryText,
          fontSize: 14,
          height: 1.45,
        ),
        bodySmall: TextStyle(
          color: secondaryText,
          fontSize: 12.5,
          height: 1.4,
        ),
      ),
    );
  }
}
