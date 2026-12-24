import 'package:flutter/material.dart';
import 'package:t2mna/core/di/service_locator.dart';
import 'package:t2mna/core/theme/theme_controller.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';

import '../theme/appearance_colors.dart';
import '../widgets/appearance_theme_selector.dart';
import '../widgets/appearance_text_scale.dart';
import '../widgets/appearance_accessibility.dart';

class AppearanceScreen extends StatefulWidget {
  const AppearanceScreen({super.key});

  @override
  State<AppearanceScreen> createState() => _AppearanceScreenState();
}

class _AppearanceScreenState extends State<AppearanceScreen> {
  ThemeController get _controller => sl<ThemeController>();
  double get _textScale => _controller.textScale;
  bool get _enhancedContrast => _controller.highContrast;
  bool get _boldText => _controller.boldText;
  bool get _reduceMotion => _controller.reduceMotion;

  AppearanceTheme get _selectedTheme {
    switch (sl<ThemeController>().preference) {
      case AppThemePreference.light:
        return AppearanceTheme.light;
      case AppThemePreference.dark:
        return AppearanceTheme.dark;
      case AppThemePreference.system:
        return AppearanceTheme.auto;
    }
  }

  void _changeTheme(AppearanceTheme theme) {
    final controller = sl<ThemeController>();
    final preference = switch (theme) {
      AppearanceTheme.light => AppThemePreference.light,
      AppearanceTheme.dark => AppThemePreference.dark,
      AppearanceTheme.auto => AppThemePreference.system,
    };
    controller.setPreference(preference);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return TeamnaHomeBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 7, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppearanceThemeSelector(
                      selectedTheme: _selectedTheme,
                      onChanged: _changeTheme,
                      isDark: isDark,
                    ),
                    const SizedBox(height: 24),
                    AppearanceTextScale(
                      value: _textScale,
                      onChanged: (value) {
                        _controller.setTextScale(value).then((_) {
                          if (mounted) setState(() {});
                        });
                      },
                      isDark: isDark,
                    ),
                    const SizedBox(height: 24),
                    AppearanceAccessibility(
                      isDark: isDark,
                      enhancedContrast: _enhancedContrast,
                      boldText: _boldText,
                      reduceMotion: _reduceMotion,
                      onEnhancedContrastChanged: (value) {
                        _controller.setHighContrast(value).then((_) {
                          if (mounted) setState(() {});
                        });
                      },
                      onBoldTextChanged: (value) {
                        _controller.setBoldText(value).then((_) {
                          if (mounted) setState(() {});
                        });
                      },
                      onReduceMotionChanged: (value) {
                        _controller.setReduceMotion(value).then((_) {
                          if (mounted) setState(() {});
                        });
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return SizedBox(
      height: 56,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          children: [
            _backButton(context),
            const Expanded(
              child: Center(
                child: Text(
                  'Appearance',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 40),
          ],
        ),
      ),
    );
  }

  Widget _backButton(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: AppearanceColors.surface(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppearanceColors.border(context)),
      ),
      child: IconButton(
        padding: EdgeInsets.zero,
        icon: Icon(
          Icons.arrow_back,
          size: 20,
          color: AppearanceColors.primary(context),
        ),
        onPressed: () => Navigator.pop(context),
      ),
    );
  }
}
