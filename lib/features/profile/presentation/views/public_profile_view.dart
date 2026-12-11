import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/di/injection.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/features/leader_workspace/presentation/leader_applicants/cubit/user_profile_cubit.dart';
import 'package:t2mna/features/profile/data/models/user_profile_model.dart';

/// Read-only public profile backed by the existing user-profile Cubit/use case.
/// It is deliberately separate from the authenticated user's editable profile.
class PublicProfileView extends StatelessWidget {
  const PublicProfileView({super.key, required this.userId});
  final String userId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => getIt<UserProfileCubit>()..getUserProfile(userId: userId),
    child: Scaffold(
      backgroundColor: AppColors.backgroundColor,
      appBar: AppBar(
        title: const Text('Developer Profile'),
        backgroundColor: AppColors.backgroundColor,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: BlocBuilder<UserProfileCubit, UserProfileState>(
        builder: (_, state) {
          if (state is UserProfileLoading || state is UserProfileInitial) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is UserProfileError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'This profile is unavailable.\n${state.message}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return _PublicProfileContent(
            profile: (state as UserProfileSuccess).profile,
          );
        },
      ),
    ),
  );
}

class _PublicProfileContent extends StatelessWidget {
  const _PublicProfileContent({required this.profile});
  final UserProfileModel profile;

  @override
  Widget build(BuildContext context) => ListView(
    padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 32.h),
    children: [
      Center(child: _Avatar(profile: profile)),
      SizedBox(height: 14.h),
      Text(
        profile.fullName.isEmpty ? 'Developer' : profile.fullName,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.titleLarge
            ?.copyWith(fontWeight: FontWeight.w700),
      ),
      if (profile.roleAndCity.trim().isNotEmpty) ...[
        SizedBox(height: 4.h),
        Text(
          profile.roleAndCity,
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.lightPrimaryColor, fontSize: 13.sp),
        ),
      ],
      if (profile.bio.trim().isNotEmpty) ...[
        SizedBox(height: 22.h),
        _Section(title: 'About', child: Text(profile.bio)),
      ],
      if (profile.skills.isNotEmpty) ...[
        SizedBox(height: 14.h),
        _Section(
          title: 'Skills & technologies',
          child: Wrap(
            spacing: 7.w,
            runSpacing: 7.h,
            children: profile.skills
                .map((skill) => Chip(label: Text(skill)))
                .toList(),
          ),
        ),
      ],
      if (profile.level.trim().isNotEmpty ||
          profile.trackTag.trim().isNotEmpty) ...[
        SizedBox(height: 14.h),
        _Section(
          title: 'Experience',
          child: Text(
            [
              profile.level,
              profile.trackTag,
            ].where((v) => v.trim().isNotEmpty).join(' · '),
          ),
        ),
      ],
      if (profile.githubUrl.trim().isNotEmpty) ...[
        SizedBox(height: 14.h),
        _Section(
          title: 'Portfolio',
          child: SelectableText(
            profile.githubUrl.trim(),
            style: const TextStyle(color: AppColors.primaryColor),
          ),
        ),
      ],
    ],
  );
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.profile});
  final UserProfileModel profile;
  @override
  Widget build(BuildContext context) => Container(
    width: 94.w,
    height: 94.w,
    clipBehavior: Clip.antiAlias,
    alignment: Alignment.center,
    decoration: const BoxDecoration(
      shape: BoxShape.circle,
      color: AppColors.lightPurpleColor,
    ),
    child: profile.photoUrl == null
        ? Text(
            profile.initials.isEmpty ? 'D' : profile.initials,
            style: TextStyle(
              color: AppColors.primaryColor,
              fontWeight: FontWeight.w700,
              fontSize: 30.sp,
            ),
          )
        : CachedNetworkImage(
            imageUrl: profile.photoUrl!,
            fit: BoxFit.cover,
            errorWidget: (_, _, _) => Text(
              profile.initials.isEmpty ? 'D' : profile.initials,
              style: TextStyle(
                color: AppColors.primaryColor,
                fontWeight: FontWeight.w700,
                fontSize: 30.sp,
              ),
            ),
          ),
  );
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(16.w),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18.r),
      border: Border.all(color: AppColors.bordercl),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        SizedBox(height: 9.h),
        child,
      ],
    ),
  );
}
