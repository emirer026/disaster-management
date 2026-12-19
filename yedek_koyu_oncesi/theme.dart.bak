import 'package:flutter/material.dart';

/// Uygulamanın ana renkleri: beton grisi zemin, koyu yazı,
/// acil durum için turuncu-kırmızı, güvende için yeşil.
class AppColors {
  static const background = Color(0xFFF3F4F6);
  static const surface = Color(0xFFFFFFFF);
  static const text = Color(0xFF14181B);
  static const muted = Color(0xFF5D666D);
  static const border = Color(0xFFD5DADE);
  static const hairline = Color(0xFFE4E7EA);
  static const track = Color(0xFFE9ECEF);
  static const primary = Color(0xFF14181B);
  static const emergency = Color(0xFFE0531C);
  static const emergencySoft = Color(0xFFFCE9E1);
  static const safe = Color(0xFF247A52);
  static const safeSoft = Color(0xFFE5F2EB);
  static const warning = Color(0xFF9A5B00);
  static const warningSoft = Color(0xFFFBF0DA);
  static const info = Color(0xFF2C6E8F);

  // Bölüm renkleri: Önce sakin mavi, Anında turuncu, Sonra yeşil.
  static const before = Color(0xFF2C6E8F);
  static const during = Color(0xFFFF6A2B);
  static const after = Color(0xFF247A52);

  // Afet anındaki koyu ekran.
  static const night = Color(0xFF0F1214);
  static const nightCard = Color(0xFF1B2024);
  static const nightText = Color(0xFFF2F3F4);
  static const nightMuted = Color(0xFF9AA3A9);
}

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: AppColors.primary).copyWith(
    primary: AppColors.primary,
    onPrimary: Colors.white,
    surface: AppColors.background,
    onSurface: AppColors.text,
    surfaceTint: Colors.transparent,
    error: AppColors.emergency,
  );
  final rounded16 = RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.background,
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(56),
        shape: rounded16,
        textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.text,
        minimumSize: const Size.fromHeight(56),
        side: const BorderSide(color: AppColors.border, width: 1.5),
        shape: rounded16,
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    chipTheme: const ChipThemeData(
      backgroundColor: AppColors.surface,
      selectedColor: Color(0xFFDCE3E8),
      side: BorderSide(color: AppColors.border),
      shape: StadiumBorder(),
      showCheckmark: false,
      labelStyle: TextStyle(color: AppColors.text, fontWeight: FontWeight.w600),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.text,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    dividerTheme: const DividerThemeData(color: AppColors.hairline, thickness: 1, space: 1),
  );
}
