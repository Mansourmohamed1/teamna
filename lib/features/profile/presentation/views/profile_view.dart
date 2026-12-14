import 'package:t2mna/core/shared/widgets/app_loading_indicator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:toastification/toastification.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/di/service_locator.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';
import 'package:t2mna/features/profile/data/models/user_profile_model.dart';
import 'package:t2mna/features/profile/data/datasources/profile_firebase_datasource.dart';
import 'package:t2mna/features/profile/presentation/cubit/profile_projects_cubit.dart';
import 'package:t2mna/features/profile/presentation/cubit/profile_projects_state.dart';
import 'package:t2mna/features/profile/presentation/views/edit_profile_view.dart';
import 'package:t2mna/features/profile/presentation/widgets/profile_header_bar.dart';
import 'package:t2mna/features/profile/presentation/widgets/profile_info_card.dart';
import 'package:t2mna/features/profile/presentation/widgets/profile_activity_timeline.dart';
import 'package:t2mna/features/profile/presentation/widgets/profile_projects_section.dart';
import 'package:t2mna/features/profile/presentation/widgets/profile_skills_card.dart';
import 'package:t2mna/features/profile/presentation/widgets/profile_stats_card.dart';
import 'package:t2mna/features/profile/presentation/widgets/profile_verified_banner.dart';
import 'package:t2mna/features/settings/presentation/pages/settings_screen.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:t2mna/features/home/presentation/cubit/home_cubit.dart';
import 'package:t2mna/features/home/presentation/cubit/home_state.dart';
import 'package:t2mna/core/utils/app_toast.dart';

import 'verification_get_started_view.dart';

class ProfileView extends StatefulWidget {
  const ProfileView({super.key});

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  final ProfileFirebaseDataSource _dataSource = ProfileFirebaseDataSource();

  late UserProfileModel _profile;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _profile = _defaultProfile();
    _loadProfile();
  }

  UserProfileModel _defaultProfile() {
    return const UserProfileModel(
      initials: 'U',
      fullName: 'User',
      roleAndCity: 'Add your role · Add your city',
      batchTag: 'Not added yet',
      trackTag: 'Not added yet',
      initiative: '',
      status: '',
      level: '',
      bio: '',
      isVerified: false,
      verificationTitle: 'Not verified',
      verificationDate: 'Complete verification to display your badge',
      projectsCount: 0,
      applicationsCount: 0,
      avgMatchPercentage: 0,
      skills: [],
      primarySkill: '',
      recentActivities: [],
    );
  }

  String _getInitials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();

    if (parts.isEmpty) return 'U';

    if (parts.length == 1) {
      return parts.first[0].toUpperCase();
    }

    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  int _getIntValue(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _getStringValue(dynamic value, {String fallback = ''}) {
    if (value == null) return fallback;

    final result = value.toString().trim();
    return result.isEmpty ? fallback : result;
  }

  List<String> _getStringList(dynamic value) {
    if (value is! List) return [];

    return value
        .map((item) => item.toString().trim())
        .where((item) => item.isNotEmpty)
        .toList();
  }

  Future<void> _loadProfile() async {
    try {
      final data = await _dataSource.getProfileData();

      if (!mounted) return;

      if (data == null) {
        setState(() {
          _profile = _defaultProfile();
        });
        return;
      }

      // Basic user information
      final loadedName = _getStringValue(
        data['fullName'] ?? data['name'],
        fallback: 'User',
      );

      final savedRoleAndCity = _getStringValue(data['roleAndCity']);

      final role = _getStringValue(
        data['role'] ?? data['discipline'],
        fallback: 'Add your role',
      );

      final city = _getStringValue(
        data['city'] ?? data['location'],
        fallback: 'Add your city',
      );

      final loadedRoleAndCity = savedRoleAndCity.isNotEmpty
          ? savedRoleAndCity
          : '$role · $city';

      // Profile Wizard information
      final initiative = _getStringValue(
        data['initiative'],
        fallback: 'Not added yet',
      );

      final round = _getStringValue(data['round'], fallback: 'Not added yet');

      final track = _getStringValue(data['track'], fallback: 'Not added yet');

      final status = _getStringValue(data['status'], fallback: 'Not added yet');

      final level = _getStringValue(data['level'], fallback: 'Not added yet');

      // Skills
      final loadedSkills = _getStringList(data['skills']);

      final primarySkill = _getStringValue(
        data['primarySkill'],
        fallback: loadedSkills.isNotEmpty ? loadedSkills.first : '',
      );

      // Profile image
      final loadedPhotoUrl = _getStringValue(
        data['photoUrl'] ?? data['profileImage'],
      );

      // Verification status
      final verificationStatus = _getStringValue(
        data['verificationStatus'],
        fallback: '',
      ).toLowerCase();

      final isVerified =
          data['isVerified'] == true || verificationStatus == 'verified';

      String defaultVerificationTitle;

      if (isVerified) {
        defaultVerificationTitle = 'Verified';
      } else if (verificationStatus == 'pending') {
        defaultVerificationTitle = 'Verification pending';
      } else {
        defaultVerificationTitle = 'Not verified';
      }

      String defaultVerificationDate;

      if (isVerified) {
        defaultVerificationDate = 'Your profile is verified';
      } else if (verificationStatus == 'pending') {
        defaultVerificationDate = 'Your verification document is under review';
      } else {
        defaultVerificationDate = 'Complete verification to display your badge';
      }

      final verificationTitle = _getStringValue(
        data['verificationTitle'],
        fallback: defaultVerificationTitle,
      );

      final verificationDate = _getStringValue(
        data['verificationDate'],
        fallback: defaultVerificationDate,
      );

      if (!mounted) return;

      setState(() {
        _profile = UserProfileModel(
          initials: _getInitials(loadedName),
          fullName: loadedName,
          roleAndCity: loadedRoleAndCity,

          // Profile Wizard fields
          initiative: initiative,
          batchTag: round,
          trackTag: track,
          status: status,
          level: level,

          // Other profile fields
          bio: _getStringValue(data['bio']),
          isVerified: isVerified,
          verificationTitle: verificationTitle,
          verificationDate: verificationDate,
          projectsCount: _getIntValue(data['projectsCount']),
          applicationsCount: _getIntValue(data['applicationsCount']),
          avgMatchPercentage: _getIntValue(data['avgMatchPercentage']),
          skills: loadedSkills,
          primarySkill: primarySkill,
          recentActivities: [],
          photoUrl: loadedPhotoUrl.isEmpty ? null : loadedPhotoUrl,
          githubUrl: _getStringValue(data['githubUrl']),
        );
      });
    } catch (e) {
      debugPrint('Profile loading error: $e');

      if (mounted) {
        AppToast.showToast(
          context: context,
          title: 'Something went wrong',
          description: 'Could not load profile data',
          type: ToastificationType.error,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _openEditProfile() async {
    final updatedProfile = await Navigator.push<UserProfileModel>(
      context,
      MaterialPageRoute(builder: (_) => EditProfileView(profile: _profile)),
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
      MaterialPageRoute(builder: (_) => const VerificationGetStartedView()),
    );
  }

  void _openSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SettingsScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: TeamnaHomeBackground(
          child: const Center(child: const AppLoadingIndicator()),
        ),
      );
    }

    return BlocProvider<ProfileProjectsCubit>(
      create: (_) => sl<ProfileProjectsCubit>()..loadProjects(),
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: TeamnaHomeBackground(
          child: SafeArea(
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

                  BlocBuilder<ProfileProjectsCubit, ProfileProjectsState>(
                    builder: (_, state) {
                      final stats = state is ProfileProjectsLoaded
                          ? state.stats
                          : null;
                      return ProfileStatsCard(
                        projectsCount: stats?.totalProjects ?? 0,
                        activeProjectsCount: stats?.activeProjects ?? 0,
                        completedProjectsCount: stats?.completedProjects ?? 0,
                      );
                    },
                  ),
                  SizedBox(height: AppSizes.md.h),

                  const ProfileProjectsSection(),
                  SizedBox(height: AppSizes.md.h),

                  ProfileSkillsCard(
                    skills: _profile.skills,
                    primarySkill: _profile.primarySkill,
                  ),
                  SizedBox(height: AppSizes.md.h),

                  BlocBuilder<HomeCubit, HomeState>(
                    builder: (_, state) => ProfileActivityTimeline(
                      activities: state is HomeLoaded
                          ? state.summary.recentActivities
                          : const [],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
