import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/features/profile/data/models/user_profile_model.dart';
import 'package:t2mna/features/profile/domain/entities/profile_display_mode.dart';
import 'package:t2mna/features/profile/presentation/widgets/unified/profile_about_section.dart';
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
    this.applicantExtraSection,
    this.extraLinks = const [],
  });

  final UserProfileModel profile;
  final ProfileDisplayMode mode;
  final ValueChanged<String> onOpenUrl;
  final Widget? heroTrailingAction;
  final Widget? applicantExtraSection;
  final List<String> extraLinks;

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
        ),
        if (applicantExtraSection != null) ...[
          SizedBox(height: 14.h),
          applicantExtraSection!,
        ],
        if (showStats) ...[
          SizedBox(height: 14.h),
          ProfileStatsSection(profile: profile),
        ],
        if (profile.bio.trim().isNotEmpty) ...[
          SizedBox(height: 14.h),
          ProfileAboutSection(bio: profile.bio),
        ],
        if (profile.skills.isNotEmpty) ...[
          SizedBox(height: 14.h),
          ProfileSkillsSection(skills: profile.skills),
        ],
        if (showTraining) ...[
          SizedBox(height: 14.h),
          ProfileEducationSection(profile: profile),
        ],
        SizedBox(height: 14.h),
        ProfilePreferencesSection(profile: profile),
        if (showLinks) ...[
          SizedBox(height: 14.h),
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
