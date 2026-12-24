import 'package:flutter/material.dart';
import 'package:t2mna/features/profile/data/models/user_profile_model.dart';

class ProfileStatsSection extends StatelessWidget {
  const ProfileStatsSection({super.key, required this.profile});

  final UserProfileModel profile;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Expanded(
            child: _StatTile(
              label: ar ? 'المشاريع' : 'Projects',
              value: profile.projectsCount,
              icon: Icons.folder_outlined,
            ),
          ),
          _Divider(color: colors.outlineVariant),
          Expanded(
            child: _StatTile(
              label: ar ? 'المهام المكتملة' : 'Tasks done',
              value: profile.tasksCompletedCount,
              icon: Icons.task_alt_rounded,
            ),
          ),
          _Divider(color: colors.outlineVariant),
          Expanded(
            child: _StatTile(
              label: ar ? 'المهارات' : 'Skills',
              value: profile.skills.length,
              icon: Icons.code_rounded,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
  });
  final String label;
  final int value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 20, color: theme.colorScheme.primary),
        const SizedBox(height: 5),
        Text(
          '$value',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          label,
          textAlign: TextAlign.center,
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) =>
      Container(width: 1, height: 48, color: color);
}
