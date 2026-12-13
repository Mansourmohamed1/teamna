import 'package:flutter/material.dart';
import 'package:t2mna/core/theme/app_theme.dart';

import '../theme/appearance_colors.dart';

enum AppearanceTheme { light, dark, auto }

class AppearanceThemeSelector extends StatelessWidget {
  final AppearanceTheme selectedTheme;
  final ValueChanged<AppearanceTheme> onChanged;
  final bool isDark;

  const AppearanceThemeSelector({
    super.key,
    required this.selectedTheme,
    required this.onChanged,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = AppearanceColors.secondary(context);
    final selectedColor = AppearanceColors.selected(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Choose how T2MNA looks on your device.',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 13,
            color: textColor,
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Text(
            'Theme',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: textColor,
            ),
          ),
        ),
        const SizedBox(height: 8),
        _themeOption(
          context: context,
          label: 'System Default',
          description: 'Follow the device appearance.',
          icon: Icons.settings_suggest_outlined,
          value: AppearanceTheme.auto,
          selectedColor: selectedColor,
          textColor: textColor,
        ),
        const SizedBox(height: 8),
        _themeOption(
          context: context,
          label: 'Light',
          description: 'Always use the Light theme.',
          icon: Icons.light_mode_outlined,
          value: AppearanceTheme.light,
          selectedColor: selectedColor,
          textColor: textColor,
        ),
        const SizedBox(height: 8),
        _themeOption(
          context: context,
          label: 'Dark',
          description: 'Always use the Dark theme.',
          icon: Icons.dark_mode_outlined,
          value: AppearanceTheme.dark,
          selectedColor: selectedColor,
          textColor: textColor,
        ),
      ],
    );
  }

  Widget _themeOption({
    required BuildContext context,
    required String label,
    required String description,
    required IconData icon,
    required AppearanceTheme value,
    required Color selectedColor,
    required Color textColor,
  }) {
    final selected = selectedTheme == value;

    return InkWell(
      onTap: () => onChanged(value),
      borderRadius: BorderRadius.circular(13),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 68,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: selected
              ? (isDark
                    ? context.appColors.selectedSurface
                    : selectedColor.withValues(alpha: 0.10))
              : AppearanceColors.surface(context),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: selected ? selectedColor : AppearanceColors.border(context),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 22, color: selected ? selectedColor : textColor),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: selected ? selectedColor : textColor,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    description,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      color: textColor,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              selected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              color: selected ? selectedColor : textColor,
            ),
          ],
        ),
      ),
    );
  }
}
