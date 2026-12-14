import 'package:flutter/material.dart';
import 'package:t2mna/core/cache/cache_helper.dart';

enum AppThemePreference { system, light, dark }

class ThemeController extends ChangeNotifier {
  ThemeController(this._cache) {
    load();
  }

  final CacheHelper _cache;

  AppThemePreference _preference = AppThemePreference.system;

  AppThemePreference get preference => _preference;

  ThemeMode get themeMode {
    switch (_preference) {
      case AppThemePreference.light:
        return ThemeMode.light;
      case AppThemePreference.dark:
        return ThemeMode.dark;
      case AppThemePreference.system:
        return ThemeMode.system;
    }
  }

  void load() {
    _preference = _fromString(_cache.themePreference);
  }

  Future<void> setPreference(AppThemePreference preference) async {
    if (_preference == preference) return;
    _preference = preference;
    notifyListeners();
    await _cache.setThemePreference(_toString(preference));
  }

  static AppThemePreference _fromString(String value) {
    switch (value) {
      case 'light':
        return AppThemePreference.light;
      case 'dark':
        return AppThemePreference.dark;
      default:
        return AppThemePreference.system;
    }
  }

  static String _toString(AppThemePreference value) {
    switch (value) {
      case AppThemePreference.light:
        return 'light';
      case AppThemePreference.dark:
        return 'dark';
      case AppThemePreference.system:
        return 'system';
    }
  }
}
