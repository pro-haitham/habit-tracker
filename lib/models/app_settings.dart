import 'package:flutter/material.dart';

enum AppThemeMode {
  warmBeige,
  dotGridCream,
  sagePaper,
  warmCharcoal,
}

enum MarkStyle {
  pastelFill,
  handDrawnCheck,
  cross,
  solidDot,
}

enum WeekPalette {
  classic,
  earthTones,
  matchaCream,
  monochrome,
}

class ThemeColors {
  final Color backgroundColor;
  final Color textColor;
  final Color outlineColor;
  final Color cardBackground;
  final bool isDark;

  const ThemeColors({
    required this.backgroundColor,
    required this.textColor,
    required this.outlineColor,
    required this.cardBackground,
    this.isDark = false,
  });

  static const Map<AppThemeMode, ThemeColors> themes = {
    AppThemeMode.warmBeige: ThemeColors(
      backgroundColor: Color(0xFFFAF7F2),
      textColor: Color(0xFF3D2E28),
      outlineColor: Color(0xFF3D2E28),
      cardBackground: Color(0xFFFAF7F2),
      isDark: false,
    ),
    AppThemeMode.dotGridCream: ThemeColors(
      backgroundColor: Color(0xFFFAF7F2),
      textColor: Color(0xFF3D2E28),
      outlineColor: Color(0xFF3D2E28),
      cardBackground: Color(0xFFFAF7F2),
      isDark: false,
    ),
    AppThemeMode.sagePaper: ThemeColors(
      backgroundColor: Color(0xFFF2F6F3),
      textColor: Color(0xFF2B3A32),
      outlineColor: Color(0xFF2B3A32),
      cardBackground: Color(0xFFF2F6F3),
      isDark: false,
    ),
    AppThemeMode.warmCharcoal: ThemeColors(
      backgroundColor: Color(0xFF1E1C1A),
      textColor: Color(0xFFEAE2D6),
      outlineColor: Color(0xFFEAE2D6),
      cardBackground: Color(0xFF282523),
      isDark: true,
    ),
  };

  static ThemeColors get(AppThemeMode mode) {
    return themes[mode] ?? themes[AppThemeMode.warmBeige]!;
  }
}
