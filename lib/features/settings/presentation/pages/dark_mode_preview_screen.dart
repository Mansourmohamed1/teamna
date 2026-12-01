
import 'package:flutter/material.dart';

import '../theme/appearance_colors.dart';
import '../widgets/appearance_theme_selector.dart';
import '../widgets/appearance_text_scale.dart';
import '../widgets/appearance_accessibility.dart';

class DarkModePreviewScreen extends StatefulWidget {
  const DarkModePreviewScreen({super.key});

  @override
  State<DarkModePreviewScreen> createState() =>
      _DarkModePreviewScreenState();
}

class _DarkModePreviewScreenState
    extends State<DarkModePreviewScreen> {
  double _textScale = 1.15;

  bool _enhancedContrast = false;
  bool _boldText = false;
  bool _reduceMotion = false;

  static const bool _isDark = true;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: AppearanceColors.darkBackground,
        fontFamily: 'Poppins',
        useMaterial3: true,
      ),
      child: Scaffold(
        backgroundColor: AppearanceColors.darkBackground,
        body: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 7, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppearanceThemeSelector(
                        selectedTheme: AppearanceTheme.dark,
                        isDark: true,
                        onChanged: (theme) {
                          if (theme != AppearanceTheme.dark) {
                            Navigator.pop(context);
                          }
                        },
                      ),
                      const SizedBox(height: 24),
                      AppearanceTextScale(
                        value: _textScale,
                        isDark: true,
                        onChanged: (value) {
                          setState(() => _textScale = value);
                        },
                      ),
                      const SizedBox(height: 24),
                      AppearanceAccessibility(
                        isDark: true,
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
                      const SizedBox(height: 24),
                      _buildCampusCard(),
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

  Widget _buildHeader() {
    return SizedBox(
      height: 56,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppearanceColors.darkSurface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: AppearanceColors.darkBorder,
                ),
              ),
              child: IconButton(
                padding: EdgeInsets.zero,
                onPressed: () => Navigator.pop(context),
                icon: const Icon(
                  Icons.arrow_back,
                  size: 20,
                  color: AppearanceColors.darkPrimary,
                ),
              ),
            ),
            const Expanded(
              child: Center(
                child: Text(
                  'Appearance',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: AppearanceColors.darkPrimary,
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

  Widget _buildCampusCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppearanceColors.darkSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppearanceColors.darkBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Campus Carpool',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppearanceColors.darkPrimary,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            '1 Back-End seat open',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              color: AppearanceColors.darkSecondary,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Icon(
                Icons.check_circle,
                size: 17,
                color: AppearanceColors.orange,
              ),
              const SizedBox(width: 7),
              const Text(
                '94% match',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppearanceColors.darkPrimary,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppearanceColors.darkSelected,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'View',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
