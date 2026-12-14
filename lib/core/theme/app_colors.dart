import 'package:flutter/material.dart';

class AppColors {
  static const Color primaryColor = Color(0xFF5B3AA8);
  static const Color lightPurpleColor = Color(0xFFEFEAFB);
  static const Color lightPrimaryColor = Color(0xFF6E6584);
  static const Color purple500 = Color(0xFF8666D0);
  static const Color backgroundColor = Color(0xFFFBF0E6);
  static const Color accentColor = Color(0xFFF0F1F2);
  static const Color blackColor = Color(0xFF030303);
  static const Color blackColor2 = Color(0xFF232325);
  static const Color greyColor = Color(0xFF66707A);
  static const Color borderColor = Color(0xFFF6F6F6);
  static const Color whiteColor = Color(0xFFFFFFFF);
  static const Color redColor = Color(0xFFE5584F);
  static const Color lighRedColor = Color(0xFFFBDCD9);
  static const Color orangeColor = Color(0xFFFF8A24);
  static const Color offwhite = Color(0xFFECF1F6);
  static const Color whitegray = Color(0xFFF6FF6);
  static const Color bordercl = Color(0xFFE9EBED);
  static const Color bottomcl = Color(0xFFFEFEFE);
  static const Color blurcl = Color(0xFFA7AEC1);
  static const Color greenColor = Color(0xFF2BA58B);
  static const Color lightGreenColor = Color(0xFFD8F1E9);
  static const Color yellowColor = Color(0xFFFBEEC8);
  static const Color textColor = Color(0xFF2D1B55);

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color surface(BuildContext context) =>
      isDark(context) ? const Color(0xFF211B30) : whiteColor;

  static Color elevatedSurface(BuildContext context) =>
      isDark(context) ? const Color(0xFF2B2340) : const Color(0xFFFFFCF8);

  static Color card(BuildContext context) =>
      isDark(context) ? const Color(0xFF211B30) : whiteColor;

  static Color input(BuildContext context) =>
      isDark(context) ? const Color(0xFF211B30) : whiteColor;

  static Color textPrimary(BuildContext context) =>
      isDark(context) ? const Color(0xFFF5F0FF) : textColor;

  static Color textSecondary(BuildContext context) =>
      isDark(context) ? const Color(0xFFB9ADC9) : greyColor;

  static Color outline(BuildContext context) =>
      isDark(context) ? const Color(0xFF382D50) : bordercl;
}
