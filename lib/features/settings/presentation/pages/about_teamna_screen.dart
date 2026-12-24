import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';

import '../widgets/about_teamna_widgets.dart';

class AboutTeamnaScreen extends StatelessWidget {
  const AboutTeamnaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return TeamnaHomeBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: AboutHeader(onBack: () => Navigator.pop(context)),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                child: Column(
                  children: [
                    const TeamnaBrand(),
                    const SizedBox(height: 18),
                    const AboutStoryCard(),
                    const SizedBox(height: 16),
                    _buildActions(context),
                    const SizedBox(height: 16),
                    Text(
                      'Made in Egypt for the Digital Egypt Pioneers Initiative community.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 12,
                        height: 1.4,
                        color: context.appColors.textSecondary,
                      ),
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

  Widget _buildActions(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).colorScheme.outline),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).colorScheme.shadow.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          AboutActionTile(
            title: 'Open-source licenses',
            icon: Icons.description_outlined,
            iconColor: context.appColors.selected,
            iconBackground: context.appColors.selectedSurface,
            onTap: () =>
                showLicensePage(context: context, applicationName: 'Teamna'),
          ),
          AboutActionTile(
            title: 'Visit Teamna website',
            icon: Icons.language,
            iconColor: context.appColors.info,
            iconBackground: context.appColors.info.withValues(alpha: 0.14),
            onTap: () async {
              bool opened = false;
              try {
                opened = await launchUrl(
                  Uri.parse('https://t2mna-f4ab0.web.app'),
                  mode: LaunchMode.externalApplication,
                );
              } catch (_) {}
              if (!opened && context.mounted)
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Could not open the website.')),
                );
            },
            isLast: true,
          ),
        ],
      ),
    );
  }
}
