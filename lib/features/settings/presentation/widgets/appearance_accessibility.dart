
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

        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: isDark
                ? const Color(0xFF24483F)
                : const Color(0xFFDDF3EA),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.verified_user_outlined,
                size: 19,
                color: isDark
                    ? const Color(0xFF8DD5B9)
                    : const Color(0xFF27866F),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  'Built to WCAG 2.1 AA. Text scales up to 200% without losing content.',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                    height: 1.5,
                    color: isDark
                        ? const Color(0xFFB6E4D2)
                        : const Color(0xFF397C69),
                  ),
                ),
              ),
            ],
          ),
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
        vertical: 11,
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: isDark
                  ? const Color(0xFF51452B)
                  : const Color(0xFFFFF0C7),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              size: 20,
              color: isDark
                  ? const Color(0xFFFFD77A)
                  : const Color(0xFF76551F),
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
                const SizedBox(height: 2),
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
          const SizedBox(width: 8),
          _CustomAppearanceSwitch(
            value: value,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _CustomAppearanceSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  const _CustomAppearanceSwitch({
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 52,
        height: 30,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: value
              ? const Color(0xFFF58220)
              : const Color(0xFFE9DDD1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: value
                ? const Color(0xFFF58220)
                : const Color(0xFF9A8D85),
            width: 1.5,
          ),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 180),
          alignment:
              value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 3,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
