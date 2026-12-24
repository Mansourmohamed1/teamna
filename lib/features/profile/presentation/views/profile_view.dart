import 'package:t2mna/core/shared/widgets/app_loading_indicator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:toastification/toastification.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/di/service_locator.dart';
import 'package:t2mna/core/services/external_link_service.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';
import 'package:t2mna/features/profile/data/models/user_profile_model.dart';
import 'package:t2mna/features/profile/data/datasources/profile_firebase_datasource.dart';
import 'package:t2mna/features/profile/presentation/cubit/profile_projects_cubit.dart';
import 'package:t2mna/features/profile/presentation/cubit/profile_projects_state.dart';
import 'package:t2mna/features/profile/presentation/views/edit_profile_view.dart';
import 'package:t2mna/features/profile/presentation/widgets/profile_header_bar.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:t2mna/features/profile/presentation/widgets/unified/profile_hero_section.dart';
import 'package:t2mna/features/profile/presentation/widgets/unified/profile_content_tabs.dart';
import 'package:t2mna/features/profile/presentation/widgets/profile_cv_panel.dart';
import 'package:t2mna/features/notifications/presentation/pages/notification_center_screen.dart';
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

  Future<void> _loadProfile() async {
    try {
      final data = await _dataSource.getProfileData();
      if (!mounted) return;
      final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
      if (data == null) {
        setState(() => _profile = _defaultProfile().copyWith(uid: uid));
        return;
      }
      final parsed = UserProfileModel.fromJson({...data, 'uid': uid});
      final verified = parsed.isVerified || data['isVerified'] == true;
      final pending = data['verificationStatus'] == 'pending';
      setState(
        () => _profile = parsed.copyWith(
          isVerified: verified,
          verificationTitle: verified
              ? 'Verified'
              : (pending ? 'Verification pending' : 'Not verified'),
          verificationDate: verified
              ? 'Your profile is verified'
              : (pending
                    ? 'Your verification document is under review'
                    : 'Complete verification to display your badge'),
        ),
      );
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
      if (mounted) setState(() => _isLoading = false);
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
      return TeamnaHomeBackground(
        child: const Scaffold(
          backgroundColor: Colors.transparent,
          body: Center(child: AppLoadingIndicator()),
        ),
      );
    }

    return BlocProvider<ProfileProjectsCubit>(
      create: (_) => sl<ProfileProjectsCubit>()..loadProjects(),
      child: TeamnaHomeBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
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
                    onNotificationsTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const NotificationCenterScreen(),
                      ),
                    ),
                    onSettingsTap: _openSettings,
                  ),
                  SizedBox(height: 12.h),

                  ProfileHeroSection(
                    profile: _profile,
                    onOpenUrl: (url) =>
                        ExternalLinkService.openWithFeedback(context, url),
                    trailingAction: IconButton(
                      visualDensity: VisualDensity.compact,
                      constraints: const BoxConstraints(
                        minWidth: 36,
                        minHeight: 36,
                      ),
                      padding: EdgeInsets.zero,
                      tooltip:
                          Localizations.localeOf(context).languageCode == 'ar'
                          ? 'تعديل الملف الشخصي'
                          : 'Edit profile',
                      onPressed: _openEditProfile,
                      icon: Icon(
                        Icons.edit_outlined,
                        size: 19,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
                  if (_profile.uid.isNotEmpty) ...[
                    SizedBox(height: 11.h),
                    ProfileCvPanel(uid: _profile.uid, isOwner: true),
                  ],
                  SizedBox(height: 11.h),

                  ProfileVerifiedBanner(
                    title: Localizations.localeOf(context).languageCode == 'ar'
                        ? (_profile.isVerified
                              ? 'موثّق'
                              : _profile.verificationTitle ==
                                    'Verification pending'
                              ? 'التوثيق قيد المراجعة'
                              : 'غير موثّق')
                        : _profile.verificationTitle,
                    subtitle:
                        Localizations.localeOf(context).languageCode == 'ar'
                        ? (_profile.isVerified
                              ? 'تم توثيق ملفك الشخصي'
                              : _profile.verificationTitle ==
                                    'Verification pending'
                              ? 'مستند التوثيق قيد المراجعة'
                              : 'أكمل التوثيق لإظهار شارتك')
                        : _profile.verificationDate,
                    onTap: _openVerification,
                  ),
                  SizedBox(height: 11.h),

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
                  SizedBox(height: 11.h),

                  ProfileContentTabs(
                    projects: const ProfileProjectsSection(),
                    skills: ProfileSkillsCard(
                      skills: _profile.skills,
                      primarySkill: _profile.primarySkill,
                    ),
                  ),
                  SizedBox(height: 11.h),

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
