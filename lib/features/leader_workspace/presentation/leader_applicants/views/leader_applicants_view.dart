import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/di/injection.dart';
import 'package:t2mna/core/shared/widgets/custom_button.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';

import 'package:t2mna/features/leader_workspace/data/models/applicant_model.dart';
import 'package:t2mna/features/leader_workspace/presentation/leader_applicants/cubit/leader_workspace_application_cubit.dart';
import 'package:t2mna/features/leader_workspace/presentation/leader_applicants/cubit/user_profile_cubit.dart';
import 'package:t2mna/features/leader_workspace/presentation/leader_applicants/widgets/applicant_card.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';

import 'package:t2mna/features/leader_workspace/presentation/leader_applicants/widgets/role_filter_tabs.dart';
import 'package:t2mna/features/leader_workspace/presentation/leader_applicants/views/applicant_details_screen.dart';

class LeaderApplicantsView extends StatelessWidget {
  const LeaderApplicantsView({
    super.key,
    required this.project,
    required this.canManageApplications,
  });

  final ProjectWorkspaceModel project;
  final bool canManageApplications;

  @override
  Widget build(BuildContext context) {
    if (!canManageApplications) {
      return const _ApplicationsPermissionNotice();
    }
    return BlocProvider(
      create: (_) =>
          getIt<LeaderWorkspaceApplicationCubit>()
            ..getApplications(projectId: project.id),

      child: LeaderApplicantsContent(project: project),
    );
  }
}

class _ApplicationsPermissionNotice extends StatelessWidget {
  const _ApplicationsPermissionNotice();
  @override
  Widget build(BuildContext context) => const Center(
    child: Padding(
      padding: EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.admin_panel_settings_outlined, size: 44),
          SizedBox(height: 12),
          Text(
            'Application management is not enabled for your role.',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    ),
  );
}

class LeaderApplicantsContent extends StatefulWidget {
  const LeaderApplicantsContent({super.key, required this.project});

  final ProjectWorkspaceModel project;

  @override
  State<LeaderApplicantsContent> createState() =>
      _LeaderApplicantsContentState();
}

class _LeaderApplicantsContentState extends State<LeaderApplicantsContent> {
  int _selectedTabIndex = 0;
  String _status = 'pending';

  late final List<String> _categories = widget.project.requiredRoles.values
      .map((role) => role.title)
      .toSet()
      .toList();

  // Get role title from category.
  String _getRoleTitle(String category) {
    return widget.project.requiredRoles.values
        .firstWhere((role) => role.title == category)
        .title;
  }

  // Get applications count for each role.
  List<String> _getTabLabels(List<ProjectApplicationModel> applications) {
    return _categories.map((category) {
      final roleTitle = _getRoleTitle(category);

      final count = applications.where((application) {
        return application.roleTitle == roleTitle &&
            application.status == 'pending';
      }).length;

      return '$category · $count';
    }).toList();
  }

  // Filter actual stored applications by selected role and status.
  List<ProjectApplicationModel> _getFilteredApplications(
    List<ProjectApplicationModel> applications,
  ) {
    if (_categories.isEmpty) {
      return applications
          .where((application) => application.status == _status)
          .toList();
    }

    final selectedCategory =
        _categories[_selectedTabIndex.clamp(0, _categories.length - 1)];
    final selectedRoleTitle = _getRoleTitle(selectedCategory);

    return applications.where((application) {
      return application.roleTitle == selectedRoleTitle &&
          application.status == _status;
    }).toList();
  }

  final Set<String> _processingApplicationIds = {};
  Future<void> _handleDecision(
    ProjectApplicationModel application, {
    required bool accepted,
  }) async {
    if (_processingApplicationIds.contains(application.id)) {
      return;
    }

    setState(() {
      _processingApplicationIds.add(application.id);
    });

    try {
      await context.read<LeaderWorkspaceApplicationCubit>().decideApplication(
        applicationId: application.id,
        accepted: accepted,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            accepted
                ? 'Application accepted successfully!'
                : 'Application rejected successfully.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Failed to ${accepted ? 'accept' : 'reject'} application: $error',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _processingApplicationIds.remove(application.id);
        });
      }
    }
  }

  Widget actionTile({
    required IconData icon,
    required Color iconColor,
    required Color iconBgColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      onTap: onTap,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.radiusXl),
      ),
      tileColor: AppColors.whiteColor,
      leading: Container(
        width: 42.w,
        height: 42.w,
        decoration: BoxDecoration(
          color: iconBgColor,
          borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        ),
        child: Icon(icon, color: iconColor, size: AppSizes.iconMedium.sp),
      ),
      title: Text(
        title,
        style: TextStyles.caption.copyWith(
          fontFamily: AppFonts.Poppins,
          color: AppColors.blackColor,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyles.caption2.copyWith(
          fontFamily: AppFonts.Poppins,
          color: AppColors.blurcl,
        ),
      ),
      trailing: Icon(
        Icons.arrow_forward_ios_rounded,
        size: 14.sp,
        color: AppColors.blurcl,
      ),
    );
  }

  Widget _buildLoading() {
    return const Center(child: CircularProgressIndicator());
  }

  Widget _buildError(String message) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(AppSizes.lg.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline_rounded,
              color: AppColors.redColor,
              size: 40.sp,
            ),
            SizedBox(height: AppSizes.md.h),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyles.caption.copyWith(
                fontFamily: AppFonts.Poppins,
                color: AppColors.redColor,
              ),
            ),
            SizedBox(height: AppSizes.lg.h),
            AppButton(
              text: 'Try again',
              onPressed: () {
                context.read<LeaderWorkspaceApplicationCubit>().getApplications(
                  projectId: widget.project.id,
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.people_outline_rounded,
            size: 55.sp,
            color: AppColors.lightPrimaryColor,
          ),
          SizedBox(height: AppSizes.md.h),
          Text(
            'No pending applicants.',
            style: TextStyles.caption.copyWith(
              fontFamily: AppFonts.Poppins,
              color: AppColors.lightPrimaryColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildApplications(List<ProjectApplicationModel> applications) {
    final filteredApplications = _getFilteredApplications(applications);

    if (filteredApplications.isEmpty) {
      return _buildEmpty();
    }

    return ListView.separated(
      padding: EdgeInsets.only(bottom: AppSizes.lg.h),
      itemCount: filteredApplications.length,
      separatorBuilder: (_, __) => SizedBox(height: 16.h),
      itemBuilder: (context, index) {
        final application = filteredApplications[index];

        // لو مفيش applicantId، اعرض الكارت من غير بيانات البروفايل.
        if (application.applicantId.trim().isEmpty) {
          return ApplicantCard(
            key: ValueKey(application.id),
            applicant: application,
            userProfile: null,
            onAccept: () {
              _handleDecision(application, accepted: true);
            },
            onReject: () {
              _handleDecision(application, accepted: false);
            },
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ApplicantDetailsScreen(
                  application: application,
                  profile: null,
                  onDecision: (accepted) =>
                      _handleDecision(application, accepted: accepted),
                ),
              ),
            ),
          );
        }

        return BlocProvider(
          key: ValueKey(application.id),
          create: (_) =>
              getIt<UserProfileCubit>()
                ..getUserProfile(userId: application.applicantId),
          child: BlocBuilder<UserProfileCubit, UserProfileState>(
            builder: (context, state) {
              return ApplicantCard(
                applicant: application,

                // هنا بنباصي UserProfileModel نفسه للكارت.
                userProfile: state is UserProfileSuccess ? state.profile : null,

                onAccept: () {
                  _handleDecision(application, accepted: true);
                },
                onReject: () {
                  _handleDecision(application, accepted: false);
                },
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ApplicantDetailsScreen(
                      application: application,
                      profile: state is UserProfileSuccess
                          ? state.profile
                          : null,
                      onDecision: (accepted) =>
                          _handleDecision(application, accepted: accepted),
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildBody() {
    return BlocBuilder<
      LeaderWorkspaceApplicationCubit,
      LeaderWorkspaceApplicationState
    >(
      builder: (context, state) {
        if (state is LeaderWorkspaceApplicationInitial ||
            state is LeaderWorkspaceApplicationLoading) {
          return _buildLoading();
        }

        if (state is LeaderWorkspaceApplicationError) {
          return _buildError(state.message);
        }

        if (state is LeaderWorkspaceApplicationSuccess) {
          return _buildApplications(state.applications);
        }

        return const SizedBox.shrink();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: AppSizes.screenHorizontalPadding.w,
      ),
      child: Column(
        children: [
          SizedBox(height: AppSizes.lg.h),

          BlocBuilder<
            LeaderWorkspaceApplicationCubit,
            LeaderWorkspaceApplicationState
          >(
            builder: (context, state) {
              if (state is LeaderWorkspaceApplicationSuccess &&
                  _categories.isNotEmpty) {
                final labels = _getTabLabels(state.applications);

                return RoleFilterTabs(
                  tabs: labels,
                  selectedIndex: _selectedTabIndex,
                  onTabSelected: (index) {
                    setState(() {
                      _selectedTabIndex = index;
                    });
                  },
                );
              }

              if (_categories.isNotEmpty) {
                return RoleFilterTabs(
                  tabs: _categories.map((category) => '$category · 0').toList(),
                  selectedIndex: _selectedTabIndex,
                  onTabSelected: (index) {
                    setState(() {
                      _selectedTabIndex = index;
                    });
                  },
                );
              }

              return const SizedBox.shrink();
            },
          ),

          SizedBox(height: AppSizes.lg.h),

          SizedBox(
            height: 40.h,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: ['pending', 'accepted', 'rejected']
                  .map(
                    (status) => Padding(
                      padding: EdgeInsetsDirectional.only(end: AppSizes.sm.w),
                      child: ChoiceChip(
                        label: Text(
                          status[0].toUpperCase() + status.substring(1),
                        ),
                        selected: _status == status,
                        onSelected: (_) => setState(() => _status = status),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),

          SizedBox(height: AppSizes.md.h),

          Expanded(child: _buildBody()),
        ],
      ),
    );
  }
}
