
import 'package:flutter/material.dart';

import '../widgets/language_screen_header.dart';
import '../widgets/language_option_tile.dart';
import '../widgets/language_tip_card.dart';

class LanguageScreen extends StatefulWidget {
  const LanguageScreen({super.key});

  @override
  State<LanguageScreen> createState() =>
      _LanguageScreenState();
}

class _LanguageScreenState extends State<LanguageScreen> {
  String selectedLanguage = 'English';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7EFEA),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const LanguageScreenHeader(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  20, 8, 20, 20,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Choose your language',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'Select the language you prefer.',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey,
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
              padding: const EdgeInsets.fromLTRB(
                20, 12, 20, 30,
              ),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context, selectedLanguage);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF8056B5),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Apply language',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ],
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
