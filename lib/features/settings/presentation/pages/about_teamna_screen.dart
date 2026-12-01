import 'package:flutter/material.dart';

import '../widgets/about_teamna_colors.dart';
import '../widgets/about_teamna_widgets.dart';

class AboutTeamnaScreen extends StatelessWidget {
  const AboutTeamnaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AboutColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 20,
              ),
              child: AboutHeader(
                onBack: () => Navigator.pop(context),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  20,
                  8,
                  20,
                  20,
                ),
                child: Column(
                  children: [
                    const TeamnaBrand(),
                    const SizedBox(height: 18),
                    const AboutStoryCard(),
                    const SizedBox(height: 16),
                    _buildActions(),
                    const SizedBox(height: 16),
                    const Text(
                      'Made in Egypt for the Digital Egypt Pioneers Initiative community.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 12,
                        height: 1.4,
                        color: AboutColors.secondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActions() {
    return Container(
      decoration: BoxDecoration(
        color: AboutColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AboutColors.border,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          AboutActionTile(
            title: 'Rate Teamna',
            icon: Icons.star_outline,
            iconColor: AboutColors.orange,
            iconBackground: AboutColors.lightOrange,
            onTap: () {},
          ),
          AboutActionTile(
            title: 'Open-source licenses',
            icon: Icons.description_outlined,
            iconColor: AboutColors.purple,
            iconBackground: AboutColors.lightPurple,
            onTap: () {},
          ),
          AboutActionTile(
            title: 'Visit teamna.app',
            icon: Icons.language,
            iconColor: AboutColors.blue,
            iconBackground: AboutColors.lightBlue,
            onTap: () {},
            isLast: true,
          ),
        ],
      ),
    );
  }
}