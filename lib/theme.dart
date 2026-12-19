import 'package:flutter/material.dart';

/// Uygulamanın ana renkleri: gece mavisi zemin, hafif açık kartlar,
/// bölüme göre renk: Önce mavi, Anında kırmızı, Sonra yeşil.
class AppColors {
  static const background = Color(0xFF0C141D);
  static const surface = Color(0xFF142030);
  static const surfaceHigh = Color(0xFF1B2A3B);
  static const text = Color(0xFFEDF2F6);
  static const muted = Color(0xFF93A2B1);
  static const border = Color(0xFF2B3C4E);
  static const hairline = Color(0xFF213144);
  static const track = Color(0xFF223246);
  static const primary = Color(0xFF2F7FE0);
  static const emergency = Color(0xFFE5484D);
  static const emergencySoft = Color(0xFF3A1A20);
  static const safe = Color(0xFF22A563);
  static const safeSoft = Color(0xFF123226);
  static const warning = Color(0xFFE6A23C);
  static const warningSoft = Color(0xFF3A2D14);
  static const info = Color(0xFF4FA3E0);
  static const infoSoft = Color(0xFF15304A);

  // Bölüm renkleri.
  static const before = Color(0xFF3D8FE0);
  static const during = Color(0xFFE5484D);
  static const after = Color(0xFF22A563);

  /// Açık renkli çizimlerdeki insan figürü: koyu gri, her zeminde belli olsun.
  static const figure = Color(0xFF262E36);

  // Afet anındaki koyu ekran.
  static const night = Color(0xFF0A0F14);
  static const nightCard = Color(0xFF18212B);
  static const nightText = Color(0xFFF2F3F4);
  static const nightMuted = Color(0xFF9AA3A9);
}

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    brightness: Brightness.dark,
  ).copyWith(
    primary: AppColors.primary,
    onPrimary: Colors.white,
    secondary: AppColors.info,
    onSecondary: Colors.white,
    secondaryContainer: AppColors.infoSoft,
    onSecondaryContainer: AppColors.text,
    surface: AppColors.background,
    onSurface: AppColors.text,
    onSurfaceVariant: AppColors.muted,
    surfaceContainerLowest: AppColors.background,
    surfaceContainerLow: AppColors.surface,
    surfaceContainer: AppColors.surface,
    surfaceContainerHigh: AppColors.surfaceHigh,
    surfaceContainerHighest: AppColors.surfaceHigh,
    surfaceTint: Colors.transparent,
    outline: AppColors.border,
    outlineVariant: AppColors.hairline,
    error: AppColors.emergency,
    onError: Colors.white,
  );
  final rounded16 = RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));
  OutlineInputBorder inputBorder(Color color) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: color, width: 1.4),
      );
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.background,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.background,
      foregroundColor: AppColors.text,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: AppColors.text),
    ),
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
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: AppColors.info),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      labelStyle: const TextStyle(color: AppColors.muted),
      hintStyle: const TextStyle(color: AppColors.muted),
      border: inputBorder(AppColors.border),
      enabledBorder: inputBorder(AppColors.border),
      focusedBorder: inputBorder(AppColors.primary),
    ),
    chipTheme: const ChipThemeData(
      backgroundColor: AppColors.surface,
      selectedColor: AppColors.infoSoft,
      side: BorderSide(color: AppColors.border),
      shape: StadiumBorder(),
      showCheckmark: false,
      labelStyle: TextStyle(color: AppColors.text, fontWeight: FontWeight.w600),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Colors.white : AppColors.muted),
      trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppColors.safe : AppColors.track),
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    ),
    dialogTheme: const DialogThemeData(backgroundColor: AppColors.surfaceHigh),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      dragHandleColor: AppColors.border,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.surfaceHigh,
      contentTextStyle: const TextStyle(color: AppColors.text, fontSize: 15),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.border),
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.primary,
      linearTrackColor: AppColors.track,
    ),
    dividerTheme: const DividerThemeData(color: AppColors.hairline, thickness: 1, space: 1),
  );
}
