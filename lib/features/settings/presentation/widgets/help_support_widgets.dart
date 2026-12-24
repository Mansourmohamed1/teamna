import 'package:flutter/material.dart';
import 'package:t2mna/core/theme/app_theme.dart';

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
                  color: Theme.of(context).colorScheme.surface,
                  border: Border.all(
                    color: Theme.of(context).colorScheme.outline,
                  ),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.arrow_back,
                  color: context.appColors.textPrimary,
                  size: 20,
                ),
              ),
            ),
            Expanded(
              child: Text(
                'Help & Support',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: context.appColors.textPrimary,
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

  const HelpSearchField({super.key, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: Theme.of(context).inputDecorationTheme.fillColor,
        border: Border.all(color: Theme.of(context).colorScheme.outline),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.search, color: context.appColors.textSecondary, size: 23),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              onChanged: onChanged,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                color: context.appColors.textPrimary,
              ),
              decoration: InputDecoration(
                hintText: 'Search for help...',
                hintStyle: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  color: context.appColors.hint,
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
        Text(
          'Popular topics',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: context.appColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),

        if (topics.isNotEmpty)
          Container(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              border: Border.all(color: Theme.of(context).colorScheme.outline),
              borderRadius: BorderRadius.circular(12),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Column(
                children: [
                  for (int i = 0; i < topics.length; i++) ...[
                    _TopicTile(
                      topic: topics[i],
                      onTap: () => onTopicTap(topics[i]),
                    ),
                    if (i != topics.length - 1)
                      Divider(
                        height: 1,
                        thickness: 1,
                        color: Theme.of(context).dividerColor,
                      ),
                  ],
                ],
              ),
            ),
          )
        else
          Text(
            'No topics found',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              color: context.appColors.textSecondary,
            ),
          ),
      ],
    );
  }
}

class _TopicTile extends StatelessWidget {
  final HelpTopic topic;
  final VoidCallback onTap;

  const _TopicTile({required this.topic, required this.onTap});

  IconData get topicIcon {
    final title = topic.title.toLowerCase();

    if (title.contains('verification')) {
      return Icons.verified_user_outlined;
    } else if (title.contains('joining') || title.contains('leaving')) {
      return Icons.person_outline;
    } else if (title.contains('blocker') || title.contains('flagging')) {
      return Icons.warning_amber_rounded;
    } else if (title.contains('account') || title.contains('password')) {
      return Icons.lock_outline;
    }

    return Icons.help_outline;
  }

  Color topicIconColor(BuildContext context) {
    final title = topic.title.toLowerCase();

    if (title.contains('verification')) {
      return const Color(0xFF27866F);
    } else if (title.contains('joining') || title.contains('leaving')) {
      return const Color(0xFF6945A5);
    } else if (title.contains('blocker') || title.contains('flagging')) {
      return const Color(0xFFD9534F);
    } else if (title.contains('account') || title.contains('password')) {
      return const Color(0xFFE58A32);
    }

    return context.appColors.selected;
  }

  Color topicIconBackground(BuildContext context) {
    final title = topic.title.toLowerCase();

    if (title.contains('verification')) {
      return const Color(0xFFDDF3EA);
    } else if (title.contains('joining') || title.contains('leaving')) {
      return const Color(0xFFEDE6FB);
    } else if (title.contains('blocker') || title.contains('flagging')) {
      return const Color(0xFFFBE2DF);
    } else if (title.contains('account') || title.contains('password')) {
      return const Color(0xFFFFE9D2);
    }

    return context.appColors.selectedSurface;
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: topicIconBackground(context),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(topicIcon, color: topicIconColor(context), size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    topic.title,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: context.appColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    topic.subtitle,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 11,
                      color: context.appColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right,
              color: context.appColors.textSecondary,
              size: 22,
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
        Text(
          'Still need a hand?',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: context.appColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),

        Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            border: Border.all(color: Theme.of(context).colorScheme.outline),
            borderRadius: BorderRadius.circular(12),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Column(
              children: [
                _ContactTile(
                  icon: Icons.mail_outline,
                  iconColor: const Color(0xFF4778C8),
                  iconBackground: const Color(0xFFE1ECFF),
                  title: 'Email support',
                  subtitle: 'support@teamna.app',
                  onTap: onEmailTap,
                ),
                Divider(
                  height: 1,
                  thickness: 1,
                  color: Theme.of(context).dividerColor,
                ),
                _ContactTile(
                  icon: Icons.flag_outlined,
                  iconColor: const Color(0xFFC84B7A),
                  iconBackground: const Color(0xFFF9E2ED),
                  title: 'Report a problem',
                  subtitle: 'Describe an issue by email',
                  onTap: onReportTap,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ContactTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBackground;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ContactTile({
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: iconBackground,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: context.appColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 11,
                      color: context.appColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right,
              color: context.appColors.textSecondary,
              size: 22,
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
        color: context.appColors.warning.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.access_time, color: context.appColors.warning, size: 20),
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
                    color: context.appColors.warning,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Sun–Thu, 9 AM – 5 PM Cairo time.',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                    color: context.appColors.warning,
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
