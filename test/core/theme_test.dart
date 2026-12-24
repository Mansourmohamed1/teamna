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
    expect(dark.background, AppTheme.darkScaffold);
    expect(dark.surface, AppTheme.darkSurface);
    expect(dark.elevatedSurface, AppTheme.darkSurfaceHigh);
    expect(dark.card, AppTheme.darkSurface);
    expect(dark.inputBackground, AppTheme.darkSurface);
    expect(dark.inputSurface, AppTheme.darkSurface);
    expect(dark.inputBorder, AppTheme.darkOutline);
    expect(dark.border, AppTheme.darkOutline);
    expect(dark.textPrimary, AppTheme.darkText);
    expect(dark.textSecondary, AppTheme.darkMuted);
    expect(dark.mutedText, AppTheme.darkMuted);
    expect(dark.icon, const Color(0xFFD0C4F0));
    expect(dark.selected, AppTheme.darkPrimary);
    expect(dark.selectedSurface, const Color(0xFF3B2A78));
    expect(dark.shimmerBase, AppTheme.darkSurface);
    expect(dark.shimmerHighlight, AppTheme.darkSurfaceHigh);
    expect(AppTheme.dark.colorScheme.primary, AppTheme.darkPrimary);
    expect(AppTheme.dark.colorScheme.secondary, const Color(0xFFFF9A3D));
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
