import 'package:flutter/material.dart';

/// Colors taken from the app design.
abstract final class AppColors {
  static const background = Color(0xFF10151C);
  static const surface = Color(0xFF1A222C);
  static const surfaceHigh = Color(0xFF243040);
  static const track = Color(0xFF2C3B4D);
  static const outline = Color(0xFF63788C);
  static const text = Color(0xFFF2F5F7);
  static const muted = Color(0xFFA9B8C6);
  static const accent = Color(0xFF3DD6C6);
  static const onAccent = Color(0xFF0B2325);
  static const error = Color(0xFFFF9A85);
}

ThemeData buildAppTheme() {
  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: BorderSide(color: color, width: width),
      );

  return ThemeData(
    colorScheme: const ColorScheme.dark(
      primary: AppColors.accent,
      onPrimary: AppColors.onAccent,
      surface: AppColors.background,
      onSurface: AppColors.text,
      error: AppColors.error,
    ),
    scaffoldBackgroundColor: AppColors.background,
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 56),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      hintStyle: const TextStyle(color: AppColors.muted),
      errorStyle: const TextStyle(color: AppColors.error, fontSize: 15),
      errorMaxLines: 4,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      enabledBorder: border(AppColors.outline),
      disabledBorder: border(AppColors.track),
      focusedBorder: border(AppColors.accent, 2),
      errorBorder: border(AppColors.error, 2),
      focusedErrorBorder: border(AppColors.error, 2),
    ),
  );
}
