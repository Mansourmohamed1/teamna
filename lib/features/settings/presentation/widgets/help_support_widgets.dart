import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'help_support_colors.dart';
import 'help_support_data.dart';

class HelpSupportHeader extends StatelessWidget {
  const HelpSupportHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          children: [
            InkWell(
              onTap: () => Navigator.pop(context),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: HelpColors.white,
                  border: Border.all(color: HelpColors.border),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(
                  Icons.arrow_back,
                  color: HelpColors.primary,
                  size: 20,
                ),
              ),
            ),
            const Expanded(
              child: Text(
                'Help & Support',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: HelpColors.primary,
                ),
              ),
            ),
            const SizedBox(width: 40),
          ],
        ),
      ),
    );
  }
}

class HelpSearchField extends StatelessWidget {
  final ValueChanged<String> onChanged;

  const HelpSearchField({
    super.key,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: HelpColors.white,
        border: Border.all(color: HelpColors.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.search,
            color: HelpColors.secondary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              onChanged: onChanged,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                color: HelpColors.primary,
              ),
              decoration: const InputDecoration(
                hintText: 'Search for help...',
                hintStyle: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  color: HelpColors.secondary,
                ),
                border: InputBorder.none,
                isCollapsed: true,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class HelpTopicsSection extends StatelessWidget {
  final List<HelpTopic> topics;
  final ValueChanged<HelpTopic> onTopicTap;

  const HelpTopicsSection({
    super.key,
    required this.topics,
    required this.onTopicTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Popular topics',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: HelpColors.primary,
          ),
        ),
        const SizedBox(height: 12),
        ...topics.map(
          (topic) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _TopicTile(
              topic: topic,
              onTap: () => onTopicTap(topic),
            ),
          ),
        ),
        if (topics.isEmpty)
          const Text(
            'No topics found',
            style: TextStyle(
              fontFamily: 'Poppins',
              color: HelpColors.secondary,
            ),
          ),
      ],
    );
  }
}

class _TopicTile extends StatelessWidget {
  final HelpTopic topic;
  final VoidCallback onTap;

  const _TopicTile({
    required this.topic,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: HelpColors.white,
          border: Border.all(color: HelpColors.border),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    topic.title,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: HelpColors.primary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    topic.subtitle,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 11,
                      color: HelpColors.secondary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right,
              color: HelpColors.secondary,
            ),
          ],
        ),
      ),
    );
  }
}

class HelpContactSection extends StatelessWidget {
  final VoidCallback onEmailTap;
  final VoidCallback onReportTap;

  const HelpContactSection({
    super.key,
    required this.onEmailTap,
    required this.onReportTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Still need a hand?',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: HelpColors.primary,
          ),
        ),
        const SizedBox(height: 12),
        _ContactTile(
          icon: Icons.mail_outline,
          title: 'Email support',
          subtitle: 'support@teamna.app',
          onTap: onEmailTap,
        ),
        const SizedBox(height: 10),
        _ContactTile(
          icon: Icons.flag_outlined,
          title: 'Report a problem',
          subtitle: 'Attach a screenshot',
          onTap: onReportTap,
        ),
      ],
    );
  }
}

class _ContactTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ContactTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: HelpColors.white,
          border: Border.all(color: HelpColors.border),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(icon, color: HelpColors.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: HelpColors.primary,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 11,
                      color: HelpColors.secondary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right,
              color: HelpColors.secondary,
            ),
          ],
        ),
      ),
    );
  }
}

class HelpResponseTip extends StatelessWidget {
  const HelpResponseTip({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: HelpColors.lightGold,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.access_time,
            color: HelpColors.gold,
            size: 20,
          ),
          SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'We reply within 1 working day',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: HelpColors.gold,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Sun–Thu, 9 AM – 5 PM Cairo time.',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                    color: HelpColors.gold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}