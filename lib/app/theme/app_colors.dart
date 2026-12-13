import 'package:flutter/material.dart';

/// Colour tokens taken from the LifeOS UI design.
/// Screens must read colours from the theme, never hardcode them.
class AppColors {
  const AppColors._();

  // Brand
  static const Color primary = Color(0xFF1E7F48);
  static const Color indigo = Color(0xFF4F5BD5);
  static const Color amber = Color(0xFFB7791F);
  static const Color violet = Color(0xFF6D5DF6);
  static const Color danger = Color(0xFFD6455B);

  // Module colours, from the logo. Use these (never the raw colours above)
  // wherever a module is shown, so Money is always amber, and so on.
  static const Color money = amber;
  static const Color time = indigo;
  static const Color health = danger;
  static const Color ai = violet;

  // Light neutrals
  static const Color lightBackground = Color(0xFFEEF6F0);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightInk = Color(0xFF0F1B18);
  static const Color lightMuted = Color(0xFF5C6B63);
  static const Color lightBorder = Color(0xFFE7EBE8);

  // Dark neutrals (derived; the design has no dark mode yet)
  static const Color darkBackground = Color(0xFF0F1B18);
  static const Color darkSurface = Color(0xFF16241F);
  static const Color darkInk = Color(0xFFE7EBE8);
  static const Color darkMuted = Color(0xFF93A29A);
  static const Color darkBorder = Color(0xFF26362F);
  static const Color darkPrimary = Color(0xFF5BC088);
}
