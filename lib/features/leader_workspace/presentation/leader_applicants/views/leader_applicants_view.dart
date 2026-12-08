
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
import 'package:t2mna/features/leader_workspace/presentation/leader_applicants/widgets/applicant_card.dart';

import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';

import 'package:t2mna/features/leader_workspace/presentation/leader_applicants/views/scope_update_bottom_sheet.dart';
import 'package:t2mna/features/leader_workspace/presentation/leader_applicants/widgets/role_filter_tabs.dart';

import 'leave_project_handoff_view.dart';
import 'transfer_leadership_view.dart';

class LeaderApplicantsView extends StatelessWidget {
  const LeaderApplicantsView({
    super.key,
    required this.project,
  });

  final ProjectWorkspaceModel project;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<LeaderWorkspaceApplicationCubit>()
        ..getApplications(projectId: project.id),
      child: LeaderApplicantsContent(project: project),
    );
  }
}

class LeaderApplicantsContent extends StatefulWidget {
  const LeaderApplicantsContent({
    super.key,
    required this.project,
  });

  final ProjectWorkspaceModel project;

  @override
  State<LeaderApplicantsContent> createState() =>
      _LeaderApplicantsContentState();
}

class _LeaderApplicantsContentState
    extends State<LeaderApplicantsContent> {
  int _selectedTabIndex = 0;

  late final List<String> _categories =
      widget.project.requiredRoles.values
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
  List<String> _getTabLabels(
    List<ProjectApplicationModel> applications,
  ) {
    return _categories.map((category) {
      final roleTitle = _getRoleTitle(category);

      final count = applications.where((application) {
        return application.roleTitle == roleTitle &&
            application.status == 'pending';
      }).length;

      return '$category · $count';
    }).toList();
  }

  // Filter pending applications by selected role.
  List<ProjectApplicationModel> _getFilteredApplications(
    List<ProjectApplicationModel> applications,
  ) {
    if (_categories.isEmpty) return [];

    final selectedCategory = _categories[_selectedTabIndex];
    final selectedRoleTitle = _getRoleTitle(selectedCategory);

    return applications.where((application) {
      return application.roleTitle == selectedRoleTitle &&
          application.status == 'pending';
    }).toList();
  }

  void _handleDecision(
    ProjectApplicationModel application, {
    required bool accepted,
  }) {
    // TODO: Connect accept/reject use cases.
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          accepted
              ? 'Application accepted!'
              : 'Application rejected.',
        ),
      ),
    );
  }

  // void showProjectActionsMenu() {
  //   showModalBottomSheet(
  //     context: context,
  //     backgroundColor: AppColors.backgroundColor,
  //     shape: RoundedRectangleBorder(
  //       borderRadius: BorderRadius.vertical(
  //         top: Radius.circular(AppSizes.radiusXxl),
  //       ),
  //     ),
  //     builder: (sheetContext) => SafeArea(
  //       child: Padding(
  //         padding: EdgeInsets.all(AppSizes.xl.w),
  //         child: Column(
  //           mainAxisSize: MainAxisSize.min,
  //           children: [
  //             Container(
  //               width: 40.w,
  //               height: 4.h,
  //               decoration: BoxDecoration(
  //                 color: AppColors.blurcl.withValues(alpha: 0.5),
  //                 borderRadius: BorderRadius.circular(
  //                   AppSizes.radiusRound,
  //                 ),
  //               ),
  //             ),

  //             SizedBox(height: AppSizes.lg.h),

  //             Text(
  //               'Team & Project Actions',
  //               style: TextStyles.title2.copyWith(
  //                 fontFamily: AppFonts.Poppins,
  //                 color: AppColors.blackColor,
  //               ),
  //             ),

  //             SizedBox(height: AppSizes.lg.h),

  //             actionTile(
  //               icon: Icons.workspace_premium_outlined,
  //               iconColor: AppColors.orangeColor,
  //               iconBgColor: AppColors.yellowColor,
  //               title: 'Transfer leadership',
  //               subtitle: 'Nominate another member to lead',
  //               onTap: () {
  //                 Navigator.pop(sheetContext);

  //                 Navigator.push(
  //                   context,
  //                   MaterialPageRoute(
  //                     builder: (_) =>
  //                         const TransferLeadershipView(),
  //                   ),
  //                 );
  //               },
  //             ),

  //             SizedBox(height: AppSizes.md.h),

  //             actionTile(
  //               icon: Icons.sync_rounded,
  //               iconColor: AppColors.primaryColor,
  //               iconBgColor:
  //                   AppColors.purple500.withValues(alpha: 0.14),
  //               title: 'Scope update alert',
  //               subtitle: 'Review & confirm updated project plan',
  //               onTap: () {
  //                 Navigator.pop(sheetContext);

  //                 ScopeUpdateBottomSheet.show(
  //                   context,
  //                   onAgree: () {
  //                     ScaffoldMessenger.of(context).showSnackBar(
  //                       const SnackBar(
  //                         content: Text(
  //                           'You agreed to the updated scope!',
  //                         ),
  //                       ),
  //                     );
  //                   },
  //                   onTalkToTeam: () {},
  //                 );
  //               },
  //             ),

  //             SizedBox(height: AppSizes.md.h),

  //             actionTile(
  //               icon: Icons.exit_to_app_rounded,
  //               iconColor: AppColors.redColor,
  //               iconBgColor: AppColors.lighRedColor,
  //               title: 'Leave project',
  //               subtitle: 'Complete mandatory handoff form',
  //               onTap: () {
  //                 Navigator.pop(sheetContext);

  //                 Navigator.push(
  //                   context,
  //                   MaterialPageRoute(
  //                     builder: (_) =>
  //                         const LeaveProjectHandoffView(),
  //                   ),
  //                 );
  //               },
  //             ),
  //           ],
  //         ),
  //       ),
  //     ),
  //   );
  // }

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
        child: Icon(
          icon,
          color: iconColor,
          size: AppSizes.iconMedium.sp,
        ),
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
    return const Center(
      child: CircularProgressIndicator(),
    );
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
                context
                    .read<LeaderWorkspaceApplicationCubit>()
                    .getApplications(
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

  Widget _buildApplications(
    List<ProjectApplicationModel> applications,
  ) {
    final filteredApplications =
        _getFilteredApplications(applications);

    if (filteredApplications.isEmpty) {
      return _buildEmpty();
    }

    return ListView.separated(
      padding: EdgeInsets.only(bottom: AppSizes.lg.h),
      itemCount: filteredApplications.length,
      separatorBuilder: (_, __) => SizedBox(height: 16.h),
      itemBuilder: (context, index) {
        final application = filteredApplications[index];

        return ApplicantCard(
          applicant: application,
          onAccept: () => _handleDecision(
            application,
            accepted: true,
          ),
          onReject: () => _handleDecision(
            application,
            accepted: false,
          ),
        );
      },
    );
  }

  Widget _buildBody() {
    return BlocBuilder<
        LeaderWorkspaceApplicationCubit,
        LeaderWorkspaceApplicationState>(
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
    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: AppSizes.screenHorizontalPadding.w,
          ),
          child: Column(
            children: [
              SizedBox(height: AppSizes.lg.h),

              BlocBuilder<
                  LeaderWorkspaceApplicationCubit,
                  LeaderWorkspaceApplicationState>(
                builder: (context, state) {
                  if (state is LeaderWorkspaceApplicationSuccess &&
                      _categories.isNotEmpty) {
                    final labels =
                        _getTabLabels(state.applications);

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
                      tabs: _categories
                          .map((category) => '$category · 0')
                          .toList(),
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

              Expanded(
                child: _buildBody(),
              ),

              // Padding(
              //   padding: EdgeInsets.only(
              //     top: AppSizes.sm.h,
              //     bottom: AppSizes.lg.h,
              //   ),
              //   child: AppButton(
              //     text: 'Team & Project Actions',
              //     width: double.infinity,
              //     onPressed: showProjectActionsMenu,
              //   ),
              // ),
            ],
          ),
        ),
      ),
    );
  }
}
