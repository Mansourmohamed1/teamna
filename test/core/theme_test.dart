import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:t2mna/core/cache/cache_helper.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/core/theme/theme_controller.dart';

void main() {
  test('themes expose distinct semantic surfaces', () {
    expect(AppTheme.light.brightness, Brightness.light);
    expect(AppTheme.dark.brightness, Brightness.dark);

    final light = AppTheme.light.extension<AppSemanticColors>()!;
    final dark = AppTheme.dark.extension<AppSemanticColors>()!;

    expect(light.background, isNot(dark.background));
    expect(light.surface, isNot(dark.surface));
    expect(light.textPrimary, isNot(dark.textPrimary));
    expect(dark.background, const Color(0xFF171321));
    expect(dark.surface, const Color(0xFF211B30));
    expect(dark.elevatedSurface, const Color(0xFF2B2340));
    expect(dark.card, const Color(0xFF211B30));
    expect(dark.inputBackground, const Color(0xFF211B30));
    expect(dark.inputSurface, const Color(0xFF211B30));
    expect(dark.inputBorder, const Color(0xFF382D50));
    expect(dark.border, const Color(0xFF382D50));
    expect(dark.textPrimary, const Color(0xFFF5F0FF));
    expect(dark.textSecondary, const Color(0xFFB9ADC9));
    expect(dark.mutedText, const Color(0xFF857895));
    expect(dark.icon, const Color(0xFFC5AEF3));
    expect(dark.selected, const Color(0xFFA98AE8));
    expect(dark.selectedSurface, const Color(0xFF382D50));
    expect(dark.shimmerBase, const Color(0xFF211B30));
    expect(dark.shimmerHighlight, const Color(0xFF382D50));
    expect(AppTheme.dark.colorScheme.primary, const Color(0xFF5B3AA8));
    expect(AppTheme.dark.colorScheme.secondary, const Color(0xFFA98AE8));
  });

  test('theme preference defaults to system', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final controller = ThemeController(CacheHelper(prefs));

    expect(controller.preference, AppThemePreference.system);
    expect(controller.themeMode, ThemeMode.system);
  });

  test('manual theme preference persists', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final controller = ThemeController(CacheHelper(prefs));

    await controller.setPreference(AppThemePreference.dark);

    expect(controller.preference, AppThemePreference.dark);
    expect(controller.themeMode, ThemeMode.dark);
    expect(prefs.getString(CacheKeys.themePreference), 'dark');
  });

  test('saved preference is restored', () async {
    SharedPreferences.setMockInitialValues({
      CacheKeys.themePreference: 'light',
    });
    final prefs = await SharedPreferences.getInstance();
    final controller = ThemeController(CacheHelper(prefs));

    expect(controller.preference, AppThemePreference.light);
    expect(controller.themeMode, ThemeMode.light);
  });
}
