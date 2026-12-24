import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:t2mna/core/cache/cache_helper.dart';
import 'package:t2mna/core/di/service_locator.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';

import '../widgets/language_screen_header.dart';
import '../widgets/language_option_tile.dart';
import '../widgets/language_tip_card.dart';

class LanguageScreen extends StatefulWidget {
  const LanguageScreen({super.key});

  @override
  State<LanguageScreen> createState() => _LanguageScreenState();
}

class _LanguageScreenState extends State<LanguageScreen> {
  late String selectedLanguage = switch (sl<CacheHelper>().languagePreference) {
    'en' => 'English',
    'ar' => 'Arabic',
    _ => 'System',
  };
  bool _saving = false;

  Future<void> _apply() async {
    if (_saving) return;
    setState(() => _saving = true);
    final code = switch (selectedLanguage) {
      'English' => 'en',
      'Arabic' => 'ar',
      _ => 'system',
    };
    try {
      await sl<CacheHelper>().setLanguagePreference(code);
      if (!mounted) return;
      final device =
          WidgetsBinding.instance.platformDispatcher.locale.languageCode;
      await context.setLocale(
        Locale(code == 'system' ? (device == 'ar' ? 'ar' : 'en') : code),
      );
      if (mounted) Navigator.of(context).pop(selectedLanguage);
    } catch (_) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save language.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return TeamnaHomeBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const LanguageScreenHeader(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Choose your language',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Select the language you prefer.',
                      style: TextStyle(
                        fontSize: 13,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                    LanguageOptionTile(
                      title: 'English',
                      subtitle: 'English language',
                      icon: Icons.language,
                      selected: selectedLanguage == 'English',
                      onTap: () => selectLanguage('English'),
                    ),
                    const SizedBox(height: 12),
                    LanguageOptionTile(
                      title: 'العربية',
                      subtitle: 'اللغة العربية',
                      icon: Icons.translate,
                      selected: selectedLanguage == 'Arabic',
                      onTap: () => selectLanguage('Arabic'),
                    ),
                    const SizedBox(height: 12),
                    LanguageOptionTile(
                      title: 'System default',
                      subtitle: 'Use your device language',
                      icon: Icons.phone_android,
                      selected: selectedLanguage == 'System',
                      onTap: () => selectLanguage('System'),
                    ),
                    const SizedBox(height: 12),
                    const LanguageTipCard(),
                  ],
                ),
              ),
            ),
            Container(
              height: 94,
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _saving ? null : _apply,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    foregroundColor: Theme.of(context).colorScheme.onPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Apply language',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }

  void selectLanguage(String language) {
    setState(() {
      selectedLanguage = language;
    });
  }
}
