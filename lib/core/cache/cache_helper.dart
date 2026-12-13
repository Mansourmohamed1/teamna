import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class CacheKeys {
  static const String hasSeenOnboarding = 'has_seen_onboarding';
  static const String profileCompleted = 'profile_completed';
  static const String wizardDraft = 'profile_wizard_draft';
  static const String themePreference = 'theme_preference';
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
}
