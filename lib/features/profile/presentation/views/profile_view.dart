
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/features/profile/data/models/user_profile_model.dart';
import 'package:t2mna/features/profile/data/datasources/profile_firebase_datasource.dart';
import 'package:t2mna/features/profile/presentation/views/edit_profile_view.dart';
import 'package:t2mna/features/profile/presentation/widgets/profile_header_bar.dart';
import 'package:t2mna/features/profile/presentation/widgets/profile_info_card.dart';
import 'package:t2mna/features/profile/presentation/widgets/profile_recent_activity_card.dart';
import 'package:t2mna/features/profile/presentation/widgets/profile_skills_card.dart';
import 'package:t2mna/features/profile/presentation/widgets/profile_stats_card.dart';
import 'package:t2mna/features/profile/presentation/widgets/profile_verified_banner.dart';
import 'package:t2mna/features/settings/presentation/pages/settings_screen.dart';

import 'verification_get_started_view.dart';

class ProfileView extends StatefulWidget {
  const ProfileView({super.key});

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  final ProfileFirebaseDataSource _dataSource =
      ProfileFirebaseDataSource();

  late UserProfileModel _profile;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _profile = _defaultProfile();
    _loadProfile();
  }

  UserProfileModel _defaultProfile() {
    return UserProfileModel(
      initials: 'NA',
      fullName: 'Nour Adel',
      roleAndCity: 'Flutter Developer · Cairo',
      batchTag: 'DEPI Round 7',
      trackTag: 'Flutter track',
      bio: 'Building mobile apps with BLoC and Firebase. Looking for a team to ship a real product.',
      isVerified: true,
      verificationTitle: 'Verified · DEPI Round 7',
      verificationDate: 'Confirmed by t2mna on 12 Oct 2026',
      projectsCount: 3,
      applicationsCount: 8,
      avgMatchPercentage: 91,
      primarySkill: 'Flutter',
      skills: const ['Flutter', 'BLoC', 'Dart', 'Firebase', 'Figma'],
      recentActivities: [
        const ProfileActivityItem(
          title: 'Accepted to Campus Carpool',
          subtitle: 'Flutter Developer · 2 days ago',
          icon: Icons.check_rounded,
          iconColor: AppColors.greenColor,
          iconBgColor: AppColors.lightGreenColor,
        ),
        ProfileActivityItem(
          title: 'Handoff filed · Study Buddy',
          subtitle: 'Seat reopened · 1 week ago',
          icon: Icons.description_outlined,
          iconColor: AppColors.primaryColor,
          iconBgColor: AppColors.purple500.withValues(alpha: 0.14),
        ),
      ],
    );
  }

  Future<void> _loadProfile() async {
    try {
      final data = await _dataSource.getProfileData();

      if (!mounted || data == null) return;

      final savedName = data['name'] as String?;
      final savedRoleAndCity = data['roleAndCity'] as String?;

      final role = data['role'] as String?;
      final city = data['city'] as String?;

      final loadedName = savedName ?? _profile.fullName;

      final loadedRoleAndCity = savedRoleAndCity ??
          [
            role ?? _profile.roleAndCity.split('·').first.trim(),
            city ?? 'Cairo',
          ].join(' · ');

      final parts = loadedName.trim().split(RegExp(r'\s+'));
      final initials = parts.length >= 2
          ? '${parts[0][0]}${parts[1][0]}'.toUpperCase()
          : loadedName.substring(
              0,
              loadedName.length >= 2 ? 2 : 1,
            ).toUpperCase();

      setState(() {
        _profile = _profile.copyWith(
          fullName: loadedName,
          initials: initials,
          roleAndCity: loadedRoleAndCity,
          bio: data['bio'] as String? ?? _profile.bio,
          githubUrl: data['githubUrl'] as String? ?? _profile.githubUrl,
          photoUrl: data['photoUrl'] as String?,
        );
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not load profile: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _openEditProfile() async {
    final updatedProfile = await Navigator.push<UserProfileModel>(
      context,
      MaterialPageRoute(
        builder: (_) => EditProfileView(profile: _profile),
      ),
    );

    if (updatedProfile != null && mounted) {
      setState(() {
        _profile = updatedProfile;
      });
    }
  }

  void _openVerification() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const VerificationGetStartedView(),
      ),
    );
  }

  void _openSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const SettingsScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: AppColors.backgroundColor,
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            AppSizes.screenHorizontalPadding.w,
            AppSizes.sm.h,
            AppSizes.screenHorizontalPadding.w,
            105.h,
          ),
          child: Column(
            children: [
              ProfileHeaderBar(
                onNotificationsTap: () {},
                onSettingsTap: _openSettings,
              ),
              SizedBox(height: AppSizes.lg.h),
              ProfileInfoCard(
                profile: _profile,
                onEditTap: _openEditProfile,
              ),
              SizedBox(height: AppSizes.md.h),
              ProfileVerifiedBanner(
                title: _profile.verificationTitle,
                subtitle: _profile.verificationDate,
                onTap: _openVerification,
              ),
              SizedBox(height: AppSizes.md.h),
              ProfileStatsCard(
                projectsCount: _profile.projectsCount,
                applicationsCount: _profile.applicationsCount,
                avgMatchPercentage: _profile.avgMatchPercentage,
              ),
              SizedBox(height: AppSizes.md.h),
              ProfileSkillsCard(
                skills: _profile.skills,
                primarySkill: _profile.primarySkill,
              ),
              SizedBox(height: AppSizes.md.h),
              ProfileRecentActivityCard(
                activities: _profile.recentActivities,
                onSeeAllTap: () {},
              ),
            ],
          ),
        ),
      ),
    );
  }
}
