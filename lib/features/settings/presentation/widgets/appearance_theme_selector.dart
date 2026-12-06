
import 'package:flutter/material.dart';
import '../theme/appearance_colors.dart';

enum AppearanceTheme {
  light,
  dark,
  auto,
}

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
    final textColor = AppearanceColors.secondary(isDark);
    final selectedColor = AppearanceColors.selected(isDark);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Text(
            'Theme',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              height: 1.4,
              fontWeight: FontWeight.w500,
              color: textColor,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: AppearanceColors.surface(isDark),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AppearanceColors.border(isDark),
            ),
          ),
          child: Row(
            children: [
              _themeItem(
                label: 'Light',
                icon: Icons.light_mode_outlined,
                value: AppearanceTheme.light,
                selectedColor: selectedColor,
                textColor: textColor,
              ),
              _themeItem(
                label: 'Dark',
                icon: Icons.dark_mode_outlined,
                value: AppearanceTheme.dark,
                selectedColor: selectedColor,
                textColor: textColor,
              ),
              _themeItem(
                label: 'Auto',
                icon: null,
                value: AppearanceTheme.auto,
                selectedColor: selectedColor,
                textColor: textColor,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _themeItem({
    required String label,
    required IconData? icon,
    required AppearanceTheme value,
    required Color selectedColor,
    required Color textColor,
  }) {
    final selected = selectedTheme == value;

    return Expanded(
      child: GestureDetector(
        onTap: () => onChanged(value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 38,
          decoration: BoxDecoration(
            color: selected ? selectedColor : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 16,
                  color: selected ? Colors.white : textColor,
                ),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: selected ? Colors.white : textColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
