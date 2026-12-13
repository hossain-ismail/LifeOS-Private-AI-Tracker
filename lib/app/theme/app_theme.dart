import 'package:flutter/material.dart';

import 'app_colors.dart';

class AppTheme {
  const AppTheme._();

  static final ThemeData light = _build(
    const ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.primary,
      onPrimary: Colors.white,
      secondary: AppColors.indigo,
      onSecondary: Colors.white,
      tertiary: AppColors.amber,
      onTertiary: Colors.white,
      error: AppColors.danger,
      onError: Colors.white,
      surface: AppColors.lightSurface,
      onSurface: AppColors.lightInk,
      onSurfaceVariant: AppColors.lightMuted,
      outline: AppColors.lightBorder,
    ),
    scaffoldBackground: AppColors.lightBackground,
  );

  static final ThemeData dark = _build(
    const ColorScheme(
      brightness: Brightness.dark,
      primary: AppColors.darkPrimary,
      onPrimary: AppColors.darkBackground,
      secondary: AppColors.violet,
      onSecondary: Colors.white,
      tertiary: AppColors.amber,
      onTertiary: Colors.white,
      error: AppColors.danger,
      onError: Colors.white,
      surface: AppColors.darkSurface,
      onSurface: AppColors.darkInk,
      onSurfaceVariant: AppColors.darkMuted,
      outline: AppColors.darkBorder,
    ),
    scaffoldBackground: AppColors.darkBackground,
  );

  static ThemeData _build(
    ColorScheme scheme, {
    required Color scaffoldBackground,
  }) {
    return ThemeData(
      useMaterial3: true,
      // Bundled fonts (offline-first). Bengali glyphs fall back to Hind Siliguri.
      fontFamily: 'Inter',
      fontFamilyFallback: const ['HindSiliguri'],
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffoldBackground,
      dividerColor: scheme.outline,
    );
  }
}
