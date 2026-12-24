import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class CacheKeys {
  static const String hasSeenOnboarding = 'has_seen_onboarding';
  static const String profileCompleted = 'profile_completed';
  static const String wizardDraft = 'profile_wizard_draft';
  static const String themePreference = 'theme_preference';
  static const String languagePreference = 'language_preference';
  static const String textScale = 'text_scale';
  static const String boldText = 'bold_text';
  static const String highContrast = 'high_contrast';
  static const String reduceMotion = 'reduce_motion';
}

class CacheHelper {
  final SharedPreferences _prefs;

  CacheHelper(this._prefs);

  Future<bool> setOnboardingSeen() =>
      _prefs.setBool(CacheKeys.hasSeenOnboarding, true);

  bool get hasSeenOnboarding =>
      _prefs.getBool(CacheKeys.hasSeenOnboarding) ?? false;

  Future<bool> setProfileCompleted(bool value) =>
      _prefs.setBool(CacheKeys.profileCompleted, value);

  bool? get isProfileCompleted => _prefs.getBool(CacheKeys.profileCompleted);

  Future<bool> saveWizardDraft(Map<String, dynamic> draft) =>
      _prefs.setString(CacheKeys.wizardDraft, jsonEncode(draft));

  Map<String, dynamic>? getWizardDraft() {
    final raw = _prefs.getString(CacheKeys.wizardDraft);
    if (raw == null) return null;
    return jsonDecode(raw) as Map<String, dynamic>;
  }

  Future<bool> clearWizardDraft() => _prefs.remove(CacheKeys.wizardDraft);

  Future<void> clearUserSession() async {
    await _prefs.remove(CacheKeys.profileCompleted);
    await _prefs.remove(CacheKeys.wizardDraft);
  }

  Future<bool> setThemePreference(String value) =>
      _prefs.setString(CacheKeys.themePreference, value);

  String get themePreference =>
      _prefs.getString(CacheKeys.themePreference) ?? 'system';

  String get languagePreference =>
      _prefs.getString(CacheKeys.languagePreference) ?? 'system';
  Future<bool> setLanguagePreference(String value) =>
      _prefs.setString(CacheKeys.languagePreference, value);

  double get textScale => (_prefs.getDouble(CacheKeys.textScale) ?? 1.0)
      .clamp(0.85, 1.3)
      .toDouble();
  bool get boldText => _prefs.getBool(CacheKeys.boldText) ?? false;
  bool get highContrast => _prefs.getBool(CacheKeys.highContrast) ?? false;
  bool get reduceMotion => _prefs.getBool(CacheKeys.reduceMotion) ?? false;
  Future<bool> setTextScale(double value) =>
      _prefs.setDouble(CacheKeys.textScale, value);
  Future<bool> setBoldText(bool value) =>
      _prefs.setBool(CacheKeys.boldText, value);
  Future<bool> setHighContrast(bool value) =>
      _prefs.setBool(CacheKeys.highContrast, value);
  Future<bool> setReduceMotion(bool value) =>
      _prefs.setBool(CacheKeys.reduceMotion, value);
}
