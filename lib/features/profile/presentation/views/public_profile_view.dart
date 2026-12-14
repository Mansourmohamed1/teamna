import 'package:t2mna/core/shared/widgets/app_loading_indicator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_design.dart';
import 'package:t2mna/core/shared/widgets/main_app_bar.dart';
import 'package:t2mna/core/di/service_locator.dart';
import 'package:t2mna/core/services/external_link_service.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';
import 'package:t2mna/features/profile/domain/entities/profile_display_mode.dart';
import 'package:t2mna/features/profile/presentation/cubit/profile_cubit.dart';
import 'package:t2mna/features/profile/presentation/cubit/profile_state.dart';
import 'package:t2mna/features/profile/presentation/widgets/unified/unified_profile_body.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_ui.dart';

/// Read-only public profile backed by the unified [ProfileCubit].
class PublicProfileView extends StatelessWidget {
  const PublicProfileView({super.key, required this.userId});
  final String userId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        sl<ProfileCubit>()
          ..loadProfile(mode: ProfileDisplayMode.public, userId: userId),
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
                return const Center(child: const AppLoadingIndicator());
              }
              if (state is ProfileError) {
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
              final loaded = state as ProfileLoaded;
              return ListView(
                padding: EdgeInsets.fromLTRB(
                  AppDesign.padding,
                  8.h,
                  AppDesign.padding,
                  32.h,
                ),
                children: [
                  UnifiedProfileBody(
                    profile: loaded.profile,
                    mode: ProfileDisplayMode.public,
                    onOpenUrl: (url) =>
                        ExternalLinkService.openWithFeedback(context, url),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    ),
  );
}
