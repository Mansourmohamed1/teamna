import 'package:t2mna/core/shared/widgets/app_loading_indicator.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_design.dart';
import 'package:t2mna/core/shared/widgets/main_app_bar.dart';
import 'package:t2mna/core/di/service_locator.dart';
import 'package:t2mna/core/services/external_link_service.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';
import 'package:t2mna/features/profile/domain/entities/profile_display_mode.dart';
import 'package:t2mna/features/profile/data/models/user_profile_model.dart';
import 'package:t2mna/features/profile/presentation/cubit/profile_cubit.dart';
import 'package:t2mna/features/profile/presentation/cubit/profile_state.dart';
import 'package:t2mna/features/profile/presentation/cubit/profile_projects_cubit.dart';
import 'package:t2mna/features/profile/presentation/widgets/profile_projects_section.dart';
import 'package:t2mna/features/profile/presentation/widgets/profile_cv_panel.dart';
import 'package:t2mna/features/profile/presentation/widgets/unified/unified_profile_body.dart';
import 'package:t2mna/features/project_chat/presentation/direct_chat_screen.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_ui.dart';

/// Read-only public profile backed by the unified [ProfileCubit].
class PublicProfileView extends StatelessWidget {
  const PublicProfileView({super.key, required this.userId});
  final String userId;

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(
        create: (_) =>
            sl<ProfileCubit>()
              ..loadProfile(mode: ProfileDisplayMode.public, userId: userId),
      ),
      BlocProvider(
        create: (_) => sl<ProfileProjectsCubit>()..loadProjects(userId: userId),
      ),
    ],
    child: TeamnaHomeBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          title: Text(
            'Developer Profile',
            style: WorkspaceTokens.headingStyle(
              context: context,
              fontSize: 18.sp,
            ),
          ),
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
        ),
        body: MainAppBarContent(
          toolbarHeight: kToolbarHeight,
          child: BlocBuilder<ProfileCubit, ProfileState>(
            builder: (context, state) {
              if (state is ProfileLoading || state is ProfileInitial) {
                return const Center(child: AppLoadingIndicator());
              }
              if (state is ProfileError) {
                final ar = Localizations.localeOf(context).languageCode == 'ar';
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          ar
                              ? 'هذا الملف غير متاح حالياً.'
                              : 'This profile is unavailable.',
                          textAlign: TextAlign.center,
                        ),
                        TextButton(
                          onPressed: () =>
                              context.read<ProfileCubit>().loadProfile(
                                mode: ProfileDisplayMode.public,
                                userId: userId,
                              ),
                          child: Text(ar ? 'حاول مجدداً' : 'Try again'),
                        ),
                      ],
                    ),
                  ),
                );
              }
              final loaded = state as ProfileLoaded;
              final currentUid = FirebaseAuth.instance.currentUser?.uid;
              return PublicProfileContent(
                profile: loaded.profile,
                userId: userId,
                currentUid: currentUid,
                projectsSection: ProfileProjectsSection(userId: userId),
                cvSection: ProfileCvPanel(uid: userId),
                onMessage: () => DirectChatScreen.open(
                  context,
                  peerUid: userId,
                  peerName: loaded.profile.fullName,
                  peerPhotoUrl: loaded.profile.photoUrl,
                ),
                onOpenUrl: (url) =>
                    ExternalLinkService.openWithFeedback(context, url),
              );
            },
          ),
        ),
      ),
    ),
  );
}

/// Read-only profile content. The message action is available to other users.
class PublicProfileContent extends StatelessWidget {
  const PublicProfileContent({
    super.key,
    required this.profile,
    required this.userId,
    required this.currentUid,
    required this.onMessage,
    required this.onOpenUrl,
    this.projectsSection,
    this.cvSection,
  });

  final UserProfileModel profile;
  final String userId;
  final String? currentUid;
  final VoidCallback onMessage;
  final ValueChanged<String> onOpenUrl;
  final Widget? projectsSection;
  final Widget? cvSection;

  @override
  Widget build(BuildContext context) {
    final canMessage =
        currentUid != null &&
        currentUid!.isNotEmpty &&
        currentUid != userId &&
        userId.trim().isNotEmpty;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppDesign.padding,
        8.h,
        AppDesign.padding,
        32.h,
      ),
      children: [
        UnifiedProfileBody(
          profile: profile,
          mode: ProfileDisplayMode.public,
          projectsSection: projectsSection,
          cvSection: cvSection,
          primaryAction: canMessage
              ? FilledButton.icon(
                  onPressed: onMessage,
                  icon: const Icon(Icons.chat_bubble_outline_rounded),
                  label: Text(ar ? 'إرسال رسالة' : 'Message'),
                )
              : null,
          onOpenUrl: onOpenUrl,
        ),
      ],
    );
  }
}
