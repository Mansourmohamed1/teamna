
import 'package:flutter/material.dart';
import '../theme/appearance_colors.dart';

class AppearanceAccessibility extends StatelessWidget {
  final bool isDark;
  final bool enhancedContrast;
  final bool boldText;
  final bool reduceMotion;

  final ValueChanged<bool> onEnhancedContrastChanged;
  final ValueChanged<bool> onBoldTextChanged;
  final ValueChanged<bool> onReduceMotionChanged;

  const AppearanceAccessibility({
    super.key,
    required this.isDark,
    required this.enhancedContrast,
    required this.boldText,
    required this.reduceMotion,
    required this.onEnhancedContrastChanged,
    required this.onBoldTextChanged,
    required this.onReduceMotionChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Text(
            'Accessibility',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              height: 1.4,
              fontWeight: FontWeight.w500,
              color: AppearanceColors.secondary(isDark),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: AppearanceColors.surface(isDark),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppearanceColors.border(isDark),
            ),
          ),
          child: Column(
            children: [
              _AccessibilityTile(
                isDark: isDark,
                icon: Icons.contrast,
                title: 'Enhanced contrast',
                subtitle: 'Stronger text and borders',
                value: enhancedContrast,
                onChanged: onEnhancedContrastChanged,
              ),
              _divider(),
              _AccessibilityTile(
                isDark: isDark,
                icon: Icons.format_bold,
                title: 'Bold text',
                subtitle: 'Make text easier to read',
                value: boldText,
                onChanged: onBoldTextChanged,
              ),
              _divider(),
              _AccessibilityTile(
                isDark: isDark,
                icon: Icons.motion_photos_off_outlined,
                title: 'Reduce motion',
                subtitle: 'Fewer animations and transitions',
                value: reduceMotion,
                onChanged: onReduceMotionChanged,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.verified_outlined,
              size: 17,
              color: AppearanceColors.secondary(isDark),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                'Built to WCAG 2.1 AA. Text scales up to 200% without losing content.',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 11,
                  height: 1.6,
                  color: AppearanceColors.secondary(isDark),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _divider() {
    return Divider(
      height: 1,
      thickness: 1,
      indent: 62,
      color: AppearanceColors.border(isDark),
    );
  }
}

class _AccessibilityTile extends StatelessWidget {
  final bool isDark;
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _AccessibilityTile({
    required this.isDark,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final primary = AppearanceColors.primary(isDark);
    final secondary = AppearanceColors.secondary(isDark);

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 10,
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: isDark
                  ? AppearanceColors.darkIconBackground
                  : AppearanceColors.lightIconBackground,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              size: 20,
              color: isDark
                  ? AppearanceColors.orange
                  : AppearanceColors.lightPrimary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 14,
                    height: 1.4,
                    fontWeight: FontWeight.w500,
                    color: primary,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    height: 1.4,
                    color: secondary,
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: value,
            onChanged: onChanged,
            activeTrackColor: AppearanceColors.selected(isDark),
            activeThumbColor: Colors.white,
            inactiveTrackColor: AppearanceColors.border(isDark),
            inactiveThumbColor: Colors.white,
          ),
        ],
      ),
    );
  }
}
