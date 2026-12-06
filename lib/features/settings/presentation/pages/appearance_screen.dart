
import 'package:flutter/material.dart';

import '../theme/appearance_colors.dart';
import '../widgets/appearance_theme_selector.dart';
import '../widgets/appearance_text_scale.dart';
import '../widgets/appearance_accessibility.dart';
import 'dark_mode_preview_screen.dart';

class AppearanceScreen extends StatefulWidget {
  const AppearanceScreen({super.key});

  @override
  State<AppearanceScreen> createState() => _AppearanceScreenState();
}

class _AppearanceScreenState extends State<AppearanceScreen> {
  AppearanceTheme _selectedTheme = AppearanceTheme.light;

  double _textScale = 1.0;

  bool _enhancedContrast = false;
  bool _boldText = false;
  bool _reduceMotion = false;

  bool get _isDark {
    if (_selectedTheme == AppearanceTheme.dark) return true;
    if (_selectedTheme == AppearanceTheme.light) return false;

    return MediaQuery.platformBrightnessOf(context) == Brightness.dark;
  }

  void _changeTheme(AppearanceTheme theme) {
    if (theme == AppearanceTheme.dark) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const DarkModePreviewScreen(),
        ),
      );
      return;
    }

    setState(() {
      _selectedTheme = theme;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = _isDark;

    return Theme(
      data: ThemeData(
        brightness: isDark ? Brightness.dark : Brightness.light,
        scaffoldBackgroundColor:
            AppearanceColors.background(isDark),
        fontFamily: 'Poppins',
        useMaterial3: true,
      ),
      child: Scaffold(
        backgroundColor: AppearanceColors.background(isDark),
        body: SafeArea(
          child: Column(
            children: [
              _buildHeader(isDark),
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
                          setState(() => _textScale = value);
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
                          setState(() => _enhancedContrast = value);
                        },
                        onBoldTextChanged: (value) {
                          setState(() => _boldText = value);
                        },
                        onReduceMotionChanged: (value) {
                          setState(() => _reduceMotion = value);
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

  Widget _buildHeader(bool isDark) {
    return SizedBox(
      height: 56,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          children: [
            _backButton(isDark),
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

  Widget _backButton(bool isDark) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: AppearanceColors.surface(isDark),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppearanceColors.border(isDark),
        ),
      ),
      child: IconButton(
        padding: EdgeInsets.zero,
        icon: Icon(
          Icons.arrow_back,
          size: 20,
          color: AppearanceColors.primary(isDark),
        ),
        onPressed: () => Navigator.pop(context),
      ),
    );
  }
}
