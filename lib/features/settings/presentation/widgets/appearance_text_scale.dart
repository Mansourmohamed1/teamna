
import 'package:flutter/material.dart';
import '../theme/appearance_colors.dart';

class AppearanceTextScale extends StatelessWidget {
  final double value;
  final ValueChanged<double> onChanged;
  final bool isDark;

  const AppearanceTextScale({
    super.key,
    required this.value,
    required this.onChanged,
    required this.isDark,
  });

  String get sizeLabel {
    if (value < 0.95) return 'Small';
    if (value <= 1.05) return 'Default';
    if (value <= 1.15) return 'Large';
    return 'Extra Large';
  }

  @override
  Widget build(BuildContext context) {
    final primary = AppearanceColors.primary(isDark);
    final secondary = AppearanceColors.secondary(isDark);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Text(
            'Text size',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: secondary,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 17, 16, 15),
          decoration: BoxDecoration(
            color: AppearanceColors.surface(isDark),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppearanceColors.border(isDark),
            ),
            boxShadow: [
              BoxShadow(
                color: primary.withValues(alpha: 0.05),
                blurRadius: 7,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Build real teams',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 16 * value,
                  height: 1.4,
                  fontWeight: FontWeight.w600,
                  color: primary,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'Preview of how text looks across Teamna.',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 14 * value,
                  height: 1.4,
                  color: secondary,
                ),
              ),
              const SizedBox(height: 22),
              SliderTheme(
                data: SliderThemeData(
                  trackHeight: 5,
                  activeTrackColor: AppearanceColors.orange,
                  inactiveTrackColor:
                      AppearanceColors.border(isDark),
                  thumbColor: Colors.white,
                  overlayColor:
                      AppearanceColors.orange.withValues(alpha: 0.12),
                  thumbShape: const RoundSliderThumbShape(
                    enabledThumbRadius: 12,
                    elevation: 2,
                  ),
                  trackShape: const RoundedRectSliderTrackShape(),
                  tickMarkShape:
                      const RoundSliderTickMarkShape(
                    tickMarkRadius: 1.5,
                  ),
                  activeTickMarkColor:
                      Colors.white.withValues(alpha: 0.5),
                  inactiveTickMarkColor:
                      AppearanceColors.secondary(isDark)
                          .withValues(alpha: 0.3),
                ),
                child: Slider(
                  min: 0.8,
                  max: 2,
                  divisions: 24,
                  value: value.clamp(0.8, 2),
                  onChanged: onChanged,
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'A',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      color: secondary,
                    ),
                  ),
                  Text(
                    '${(value * 100).round()}% · $sizeLabel',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: primary,
                    ),
                  ),
                  Text(
                    'A',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 20,
                      color: secondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
