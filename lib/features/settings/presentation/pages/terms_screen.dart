import 'package:flutter/material.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';

import '../widgets/terms_header.dart';
import '../widgets/terms_tab_switcher.dart';
import '../widgets/terms_version_info.dart';
import '../widgets/terms_content_card.dart';
import '../widgets/terms_download_button.dart';

class TermsScreen extends StatefulWidget {
  const TermsScreen({super.key});

  @override
  State<TermsScreen> createState() => _TermsScreenState();
}

class _TermsScreenState extends State<TermsScreen> {
  int selectedTab = 0;

  @override
  Widget build(BuildContext context) {
    return TeamnaHomeBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
        child: Column(
          children: [
            const TermsHeader(),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Column(
                  children: [
                    TermsTabSwitcher(
                      selectedIndex: selectedTab,
                      onChanged: (index) {
                        setState(() => selectedTab = index);
                      },
                    ),
                    const SizedBox(height: 14),
                    const TermsVersionInfo(),
                    const SizedBox(height: 14),
                    Expanded(
                      child: TermsContentCard(isPrivacy: selectedTab == 1),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
              child: TermsDownloadButton(isPrivacy: selectedTab == 1),
            ),
          ],
        ),
      ),
      ),
    );
  }
}
