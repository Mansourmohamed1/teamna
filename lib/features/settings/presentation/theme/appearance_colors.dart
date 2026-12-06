
import 'package:flutter/material.dart';

class AppearanceColors {
  AppearanceColors._();

  // Light theme
  static const lightBackground = Color(0xFFFBF0E6);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightPrimary = Color(0xFF2D1B55);
  static const lightSecondary = Color(0xFF6E6584);
  static const lightBorder = Color(0xFFEBDDCF);
  static const lightSelected = Color(0xFF5B3AA8);
  static const lightOrange = Color(0xFFF58A2B);
  static const lightIconBackground = Color(0xFFFBEEC8);

  // Dark theme
  static const darkBackground = Color(0xFF1C1236);
  static const darkSurface = Color(0xFF2A1D4D);
  static const darkPrimary = Color(0xFFF4EEFF);
  static const darkSecondary = Color(0xFFBCB0D9);
  static const darkBorder = Color(0xFF3F3068);
  static const darkSelected = Color(0xFF7B5CD6);
  static const darkIconBackground = Color(0xFF4A3A1C);

  static const orange = Color(0xFFF58A2B);

  static Color background(bool isDark) =>
      isDark ? darkBackground : lightBackground;

  static Color surface(bool isDark) =>
      isDark ? darkSurface : lightSurface;

  static Color primary(bool isDark) =>
      isDark ? darkPrimary : lightPrimary;

  static Color secondary(bool isDark) =>
      isDark ? darkSecondary : lightSecondary;

  static Color border(bool isDark) =>
      isDark ? darkBorder : lightBorder;

  static Color selected(bool isDark) =>
      isDark ? darkSelected : lightSelected;
}
