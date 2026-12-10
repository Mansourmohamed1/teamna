import 'package:flutter/material.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/features/leader_workspace/data/models/applicant_model.dart';
import 'package:t2mna/features/profile/data/models/user_profile_model.dart';

class ApplicantDetailsScreen extends StatelessWidget {
  const ApplicantDetailsScreen({
    super.key,
    required this.application,
    required this.profile,
    required this.onDecision,
  });
  final ProjectApplicationModel application;
  final UserProfileModel? profile;
  final Future<void> Function(bool accepted) onDecision;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.backgroundColor,
    appBar: AppBar(
      backgroundColor: AppColors.backgroundColor,
      scrolledUnderElevation: 0,
      title: const Text('Applicant details'),
    ),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
      children: [
        _ProfileHeader(profile: profile, role: application.roleTitle),
        const SizedBox(height: 14),
        _Section(
          title: 'Application',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Row('Applied role', application.roleTitle),
              _Row(
                'Availability',
                application.weeklyHours.isEmpty
                    ? 'Not provided'
                    : '${application.weeklyHours} / week',
              ),
              _Row(
                'Days',
                application.availableDays.isEmpty
                    ? 'Not provided'
                    : application.availableDays.join(', '),
              ),
              const SizedBox(height: 10),
              Text(
                'Pitch',
                style: TextStyles.caption.copyWith(
                  color: AppColors.primaryColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                application.pitch.isEmpty
                    ? 'No pitch was provided.'
                    : application.pitch,
                style: TextStyles.caption2.copyWith(
                  color: AppColors.greyColor,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _Section(
          title: 'Profile',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if ((profile?.bio ?? '').isNotEmpty)
                _TextBlock('Bio', profile!.bio),
              if ((profile?.skills ?? const <String>[]).isNotEmpty) ...[
                Text(
                  'Skills',
                  style: TextStyles.caption.copyWith(
                    color: AppColors.primaryColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 7),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: profile!.skills
                      .map((skill) => Chip(label: Text(skill)))
                      .toList(),
                ),
              ],
              if ((profile?.githubUrl ?? '').isNotEmpty)
                _Row('GitHub', profile!.githubUrl),
              if (application.portfolioLinks.isNotEmpty)
                _Row('Portfolio', application.portfolioLinks.join('\n')),
              if (profile == null)
                Text(
                  'Profile information is unavailable. Review the application details above.',
                  style: TextStyles.caption2.copyWith(
                    color: AppColors.greyColor,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        if (application.status == 'pending')
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _confirm(context, false),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.redColor,
                  ),
                  child: const Text('Reject'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: () => _confirm(context, true),
                  child: const Text('Accept'),
                ),
              ),
            ],
          ),
      ],
    ),
  );
  Future<void> _confirm(BuildContext context, bool accepted) async {
    final proceed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(accepted ? 'Accept application?' : 'Reject application?'),
        content: Text(
          accepted
              ? 'This adds the applicant to the project if they are not already a member.'
              : 'The applicant will see this application as rejected.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(accepted ? 'Accept' : 'Reject'),
          ),
        ],
      ),
    );
    if (proceed != true || !context.mounted) return;
    try {
      await onDecision(accepted);
      if (context.mounted) Navigator.pop(context);
    } catch (_) {}
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.profile, required this.role});
  final UserProfileModel? profile;
  final String role;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(17),
    decoration: BoxDecoration(
      color: AppColors.primaryColor,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      children: [
        CircleAvatar(
          radius: 28,
          backgroundColor: Colors.white.withValues(alpha: .18),
          backgroundImage: profile?.photoUrl?.isNotEmpty == true
              ? NetworkImage(profile!.photoUrl!)
              : null,
          child: profile?.photoUrl?.isNotEmpty == true
              ? null
              : Text(
                  profile?.initials ?? '?',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                profile?.fullName.isNotEmpty == true
                    ? profile!.fullName
                    : 'Applicant',
                style: TextStyles.title2.copyWith(color: Colors.white),
              ),
              Text(
                [profile?.roleAndCity, role]
                    .whereType<String>()
                    .where((value) => value.isNotEmpty)
                    .join(' · '),
                style: TextStyles.caption2.copyWith(
                  color: Colors.white.withValues(alpha: .85),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.primaryColor.withValues(alpha: .08)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyles.body.copyWith(color: AppColors.primaryColor),
        ),
        const SizedBox(height: 10),
        child,
      ],
    ),
  );
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value);
  final String label, value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 92,
          child: Text(
            label,
            style: TextStyles.caption2.copyWith(color: AppColors.greyColor),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyles.caption2.copyWith(color: AppColors.primaryColor),
            textAlign: TextAlign.end,
          ),
        ),
      ],
    ),
  );
}

class _TextBlock extends StatelessWidget {
  const _TextBlock(this.label, this.value);
  final String label, value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyles.caption.copyWith(
            color: AppColors.primaryColor,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          value,
          style: TextStyles.caption2.copyWith(
            color: AppColors.greyColor,
            height: 1.5,
          ),
        ),
      ],
    ),
  );
}
