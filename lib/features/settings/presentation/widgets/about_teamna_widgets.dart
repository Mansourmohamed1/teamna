
import 'package:flutter/material.dart';
import 'about_teamna_colors.dart';

class AboutHeader extends StatelessWidget {
  final VoidCallback onBack;

  const AboutHeader({super.key, required this.onBack});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back),
            color: AboutColors.primary,
            style: IconButton.styleFrom(
              backgroundColor: Colors.white,
              fixedSize: const Size(40, 40),
            ),
          ),
          const Expanded(
            child: Center(
              child: Text(
                'About Teamna',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AboutColors.primary,
                ),
              ),
            ),
          ),
          const SizedBox(width: 40),
        ],
      ),
    );
  }
}

class TeamnaBrand extends StatelessWidget {
  const TeamnaBrand({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 134,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ShaderMask(
            shaderCallback: (bounds) => const LinearGradient(
              colors: [
                AboutColors.purple,
                AboutColors.orange,
              ],
            ).createShader(bounds),
            child: const Text(
              'TEAMNA',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 42,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: -1,
              ),
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'Find your people. Build real teams.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 14,
              color: AboutColors.secondary,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 4,
            ),
            decoration: BoxDecoration(
              color: AboutColors.lightPurple,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'Version 1.0.0 · Build 24',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: AboutColors.purple,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AboutStoryCard extends StatelessWidget {
  const AboutStoryCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AboutColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AboutColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Why we built it',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AboutColors.primary,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Talented graduates from DEPI, NTI and ITI often finish training alone. Teamna matches complementary skills, keeps teams accountable and makes sure projects survive when someone leaves.',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 14,
              height: 1.43,
              color: AboutColors.secondary,
            ),
          ),
        ],
      ),
    );
  }
}

class AboutActionTile extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color iconColor;
  final Color iconBackground;
  final VoidCallback onTap;
  final bool isLast;

  const AboutActionTile({
    super.key,
    required this.title,
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
    required this.onTap,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 52,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          border: isLast
              ? null
              : const Border(
                  bottom: BorderSide(color: AboutColors.border),
                ),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: iconBackground,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 20, color: iconColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AboutColors.primary,
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right,
              color: AboutColors.secondary,
              size: 22,
            ),
          ],
        ),
      ),
    );
  }
}
