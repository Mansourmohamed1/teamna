import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/features/profile/data/models/user_profile_model.dart';
import 'package:t2mna/features/profile/domain/entities/profile_display_mode.dart';
import 'package:t2mna/features/profile/presentation/widgets/unified/profile_content_tabs.dart';
import 'package:t2mna/features/profile/presentation/widgets/unified/profile_education_section.dart';
import 'package:t2mna/features/profile/presentation/widgets/unified/profile_hero_section.dart';
import 'package:t2mna/features/profile/presentation/widgets/unified/profile_links_section.dart';
import 'package:t2mna/features/profile/presentation/widgets/unified/profile_preferences_section.dart';
import 'package:t2mna/features/profile/presentation/widgets/unified/profile_skills_section.dart';
import 'package:t2mna/features/profile/presentation/widgets/unified/profile_stats_section.dart';

class UnifiedProfileBody extends StatelessWidget {
  const UnifiedProfileBody({
    super.key,
    required this.profile,
    required this.mode,
    required this.onOpenUrl,
    this.heroTrailingAction,
    this.primaryAction,
    this.applicantExtraSection,
    this.extraLinks = const [],
    this.projectsSection,
    this.cvSection,
  });

  final UserProfileModel profile;
  final ProfileDisplayMode mode;
  final ValueChanged<String> onOpenUrl;
  final Widget? heroTrailingAction;
  final Widget? primaryAction;
  final Widget? applicantExtraSection;
  final List<String> extraLinks;
  final Widget? projectsSection;
  final Widget? cvSection;

  @override
  Widget build(BuildContext context) {
    final isOwner = mode == ProfileDisplayMode.owner;
    final showStats = isOwner || profile.showStatsPublicly;
    final showTraining = isOwner || profile.showTrainingPublicly;
    final showLinks = isOwner || profile.showLinksPublicly;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProfileHeroSection(
          profile: profile,
          trailingAction: heroTrailingAction,
          onOpenUrl: showLinks ? onOpenUrl : null,
        ),
        if (cvSection != null) ...[SizedBox(height: 11.h), cvSection!],
        if (primaryAction != null) ...[SizedBox(height: 10.h), primaryAction!],
        if (applicantExtraSection != null) ...[
          SizedBox(height: 11.h),
          applicantExtraSection!,
        ],
        if (showStats) ...[
          SizedBox(height: 11.h),
          ProfileStatsSection(profile: profile),
        ],
        if (projectsSection != null) ...[
          SizedBox(height: 11.h),
          ProfileContentTabs(
            projects: projectsSection!,
            skills: profile.skills.isEmpty
                ? Text(
                    Localizations.localeOf(context).languageCode == 'ar'
                        ? 'لم تتم إضافة مهارات بعد'
                        : 'No skills added yet',
                  )
                : ProfileSkillsSection(skills: profile.skills),
          ),
        ] else if (profile.skills.isNotEmpty) ...[
          SizedBox(height: 11.h),
          ProfileSkillsSection(skills: profile.skills),
        ],
        if (showTraining) ...[
          SizedBox(height: 11.h),
          ProfileEducationSection(profile: profile),
        ],
        SizedBox(height: 11.h),
        ProfilePreferencesSection(profile: profile),
        if (showLinks) ...[
          SizedBox(height: 11.h),
          ProfileLinksSection(
            profile: profile,
            onOpenUrl: onOpenUrl,
            extraLinks: extraLinks,
          ),
        ],
      ],
    );
  }
}
