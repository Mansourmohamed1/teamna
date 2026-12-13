import 'package:flutter/material.dart';
import 'package:t2mna/core/theme/app_theme.dart';

class AppearanceColors {
  AppearanceColors._();

  static const orange = Color(0xFFF58A2B);

  static Color background(BuildContext context) => context.appColors.background;

  static Color surface(BuildContext context) => context.appColors.card;

  static Color primary(BuildContext context) => context.appColors.textPrimary;

  static Color secondary(BuildContext context) =>
      context.appColors.textSecondary;

  static Color border(BuildContext context) => context.appColors.border;

  static Color selected(BuildContext context) => context.appColors.selected;
}
