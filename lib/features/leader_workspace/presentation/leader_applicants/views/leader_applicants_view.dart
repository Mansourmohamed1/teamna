import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:toastification/toastification.dart';
import 'package:t2mna/core/constants/app_design.dart';
import 'package:t2mna/core/di/injection.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/features/leader_workspace/data/models/applicant_model.dart';
import 'package:t2mna/features/leader_workspace/presentation/leader_applicants/cubit/leader_workspace_application_cubit.dart';
import 'package:t2mna/features/leader_workspace/presentation/leader_applicants/cubit/user_profile_cubit.dart';
import 'package:t2mna/features/leader_workspace/presentation/leader_applicants/views/applicant_details_screen.dart';
import 'package:t2mna/features/leader_workspace/presentation/leader_applicants/widgets/applicant_card.dart';
import 'package:t2mna/features/profile/data/models/user_profile_model.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_ui.dart';
import 'package:t2mna/core/utils/app_toast.dart';

class LeaderApplicantsView extends StatelessWidget {
  const LeaderApplicantsView({
    super.key,
    required this.project,
    required this.canManageApplications,
    this.applicationCubit,
    this.profileCubitBuilder,
  });

  final ProjectWorkspaceModel project;
  final bool canManageApplications;
  final LeaderWorkspaceApplicationCubit? applicationCubit;
  final UserProfileCubit Function()? profileCubitBuilder;

  @override
  Widget build(BuildContext context) {
    if (!canManageApplications) {
      return Padding(
        padding: EdgeInsets.all(AppDesign.padding),
        child: const Center(
          child: WorkspaceEmptyState(
            icon: Icons.admin_panel_settings_outlined,
            title: 'Applications Restricted',
            subtitle: 'Application management is not enabled for your role in this workspace.',
          ),
        ),
      );
    }

    if (applicationCubit != null) {
      return BlocProvider.value(
        value: applicationCubit!,
        child: LeaderApplicantsContent(
          project: project,
          profileCubitBuilder: profileCubitBuilder,
        ),
      );
    }

    return BlocProvider(
      create: (_) =>
          getIt<LeaderWorkspaceApplicationCubit>()
            ..getApplications(projectId: project.id),
      child: LeaderApplicantsContent(
        project: project,
        profileCubitBuilder: profileCubitBuilder,
      ),
    );
  }
}

class LeaderApplicantsContent extends StatefulWidget {
  const LeaderApplicantsContent({
    super.key,
    required this.project,
    this.profileCubitBuilder,
  });

  final ProjectWorkspaceModel project;
  final UserProfileCubit Function()? profileCubitBuilder;

  @override
  State<LeaderApplicantsContent> createState() =>
      _LeaderApplicantsContentState();
}

class _LeaderApplicantsContentState extends State<LeaderApplicantsContent> {
  final _searchController = TextEditingController();
  String _query = '';
  String? _selectedRole;
  String _statusFilter = 'all';
  final Set<String> _processingApplicationIds = {};
  final Map<String, UserProfileModel> _resolvedProfiles = {};

  late final List<String> _roleCategories = {
    ...widget.project.requiredRoles.values.map((role) => role.title),
  }.where((r) => r.trim().isNotEmpty).toList();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<ProjectApplicationModel> _filterApplications(
    List<ProjectApplicationModel> applications,
  ) {
    final q = _query.trim().toLowerCase();
    return applications.where((app) {
      if (_selectedRole != null && app.roleTitle != _selectedRole) {
        return false;
      }
      if (_statusFilter != 'all' &&
          app.status.trim().toLowerCase() != _statusFilter) {
        return false;
      }
      if (q.isEmpty) return true;
      final profile = _resolvedProfiles[app.applicantId];
      final haystack = [
        profile?.fullName ?? '',
        profile?.roleAndCity ?? '',
        ...(profile?.skills ?? const <String>[]),
        app.roleTitle,
        app.pitch,
      ].join(' ').toLowerCase();
      return haystack.contains(q);
    }).toList();
  }

  Future<void> _confirmAndDecide(
    ProjectApplicationModel application, {
    required bool accepted,
  }) async {
    final confirmed = await WorkspaceConfirmationDialog.show(
      context,
      title: accepted ? 'Accept Application?' : 'Reject Application?',
      message: accepted
          ? 'This adds the applicant to ${widget.project.projectName} for the ${application.roleTitle} role.'
          : 'The applicant will see this application as rejected.',
      confirmLabel: accepted ? 'Accept' : 'Reject',
      isDestructive: !accepted,
      icon: accepted
          ? Icons.person_add_alt_1_outlined
          : Icons.person_off_outlined,
    );
    if (!confirmed || !mounted) return;
    await _handleDecision(application, accepted: accepted);
  }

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

      AppToast.showToast(
        context: context,
        title: 'Completed successfully',
        description: accepted
            ? 'Application accepted successfully.'
            : 'Application rejected.',
        type: ToastificationType.success,
      );
    } catch (error) {
      if (!mounted) return;

      AppToast.showToast(
        context: context,
        title: 'Something went wrong',
        description:
            'Failed to ${accepted ? 'accept' : 'reject'} application: $error',
        type: ToastificationType.error,
      );
    } finally {
      if (mounted) {
        setState(() {
          _processingApplicationIds.remove(application.id);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<
      LeaderWorkspaceApplicationCubit,
      LeaderWorkspaceApplicationState
    >(
      builder: (context, state) {
        final applications = state is LeaderWorkspaceApplicationSuccess
            ? state.applications
            : const <ProjectApplicationModel>[];
        final pendingCount = applications
            .where((a) => a.status.trim().toLowerCase() == 'pending')
            .length;
        final acceptedCount = applications
            .where((a) => a.status.trim().toLowerCase() == 'accepted')
            .length;
        final rejectedCount = applications
            .where((a) => a.status.trim().toLowerCase() == 'rejected')
            .length;

        final allRoles = {
          ..._roleCategories,
          ...applications
              .map((a) => a.roleTitle.trim())
              .where((r) => r.isNotEmpty),
        }.toList();

        return Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                AppDesign.padding,
                14.h,
                AppDesign.padding,
                10.h,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  WorkspaceSectionHeader(
                    title: 'Applications',
                    subtitle: 'Review candidates and grow your project team',
                    count: applications.length,
                    trailing: pendingCount > 0
                        ? WorkspaceStatusBadge(
                            label: '$pendingCount pending',
                            color: AppColors.orangeColor,
                            backgroundColor: WorkspaceTokens.softOrange,
                            compact: true,
                          )
                        : null,
                  ),
                  SizedBox(height: 12.h),
                  WorkspaceSearchField(
                    controller: _searchController,
                    query: _query,
                    hintText: 'Search applicants, skills, or pitch...',
                    onChanged: (value) => setState(() => _query = value),
                  ),
                  if (allRoles.isNotEmpty) ...[
                    SizedBox(height: 10.h),
                    WorkspaceFilterPillBar<String?>(
                      selectedValue: _selectedRole,
                      onSelected: (value) =>
                          setState(() => _selectedRole = value),
                      items: [
                        WorkspaceFilterItem<String?>(
                          value: null,
                          label: 'All Roles',
                          count: applications.length,
                        ),
                        ...allRoles.map(
                          (role) => WorkspaceFilterItem<String?>(
                            value: role,
                            label: role,
                            count: applications
                                .where(
                                  (a) =>
                                      a.roleTitle == role &&
                                      a.status.toLowerCase() == 'pending',
                                )
                                .length,
                          ),
                        ),
                      ],
                    ),
                  ],
                  SizedBox(height: 8.h),
                  WorkspaceFilterPillBar<String>(
                    selectedValue: _statusFilter,
                    onSelected: (value) =>
                        setState(() => _statusFilter = value),
                    items: [
                      WorkspaceFilterItem(
                        value: 'all',
                        label: 'All',
                        count: applications.length,
                      ),
                      WorkspaceFilterItem(
                        value: 'pending',
                        label: 'Pending',
                        count: pendingCount,
                        dotColor: AppColors.orangeColor,
                      ),
                      WorkspaceFilterItem(
                        value: 'accepted',
                        label: 'Accepted',
                        count: acceptedCount,
                        dotColor: AppColors.greenColor,
                      ),
                      WorkspaceFilterItem(
                        value: 'rejected',
                        label: 'Rejected',
                        count: rejectedCount,
                        dotColor: AppColors.redColor,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(child: _buildBody(context, state, applications)),
          ],
        );
      },
    );
  }

  Widget _buildBody(
    BuildContext context,
    LeaderWorkspaceApplicationState state,
    List<ProjectApplicationModel> applications,
  ) {
    if (state is LeaderWorkspaceApplicationInitial ||
        state is LeaderWorkspaceApplicationLoading) {
      return WorkspaceLoadingSkeleton(
        padding: EdgeInsets.fromLTRB(
          AppDesign.padding,
          4.h,
          AppDesign.padding,
          96.h,
        ),
      );
    }

    if (state is LeaderWorkspaceApplicationError) {
      return Padding(
        padding: EdgeInsets.all(AppDesign.padding),
        child: WorkspaceErrorState(
          title: 'Could Not Load Applications',
          message: state.message,
          onRetry: () => context
              .read<LeaderWorkspaceApplicationCubit>()
              .getApplications(projectId: widget.project.id),
        ),
      );
    }

    final filtered = _filterApplications(applications);

    if (filtered.isEmpty) {
      final hasFilter =
          _query.trim().isNotEmpty ||
          _selectedRole != null ||
          _statusFilter != 'all';
      return ListView(
        padding: EdgeInsets.all(AppDesign.padding),
        children: [
          SizedBox(height: 18.h),
          WorkspaceEmptyState(
            icon: Icons.people_outline_rounded,
            title: hasFilter ? 'No Matching Applicants' : 'No Applications Yet',
            subtitle: hasFilter
                ? 'Try switching status or role filters to see other applicants.'
                : 'When developers apply to your open roles, they will appear here.',
            actionLabel: hasFilter ? 'Reset Filters' : null,
            onAction: hasFilter
                ? () {
                    _searchController.clear();
                    setState(() {
                      _query = '';
                      _selectedRole = null;
                      _statusFilter = 'all';
                    });
                  }
                : null,
          ),
        ],
      );
    }

    return ListView.separated(
      padding: EdgeInsets.fromLTRB(
        AppDesign.padding,
        4.h,
        AppDesign.padding,
        96.h,
      ),
      itemCount: filtered.length,
      separatorBuilder: (_, _) => SizedBox(height: 12.h),
      itemBuilder: (context, index) {
        final application = filtered[index];
        final isProcessing = _processingApplicationIds.contains(application.id);

        if (application.applicantId.trim().isEmpty) {
          return ApplicantCard(
            key: ValueKey(application.id),
            applicant: application,
            userProfile: null,
            isProcessing: isProcessing,
            onAccept: () => _confirmAndDecide(application, accepted: true),
            onReject: () => _confirmAndDecide(application, accepted: false),
            onTap: () => _openDetails(application, null),
          );
        }

        return BlocProvider(
          key: ValueKey(application.id),
          create: (_) =>
              (widget.profileCubitBuilder?.call() ?? getIt<UserProfileCubit>())
                ..getUserProfile(userId: application.applicantId),
          child: BlocConsumer<UserProfileCubit, UserProfileState>(
            listener: (context, profileState) {
              if (profileState is UserProfileSuccess) {
                _resolvedProfiles[application.applicantId] =
                    profileState.profile;
              }
            },
            builder: (context, profileState) {
              final profile = profileState is UserProfileSuccess
                  ? profileState.profile
                  : _resolvedProfiles[application.applicantId];
              return ApplicantCard(
                applicant: application,
                userProfile: profile,
                isProcessing: isProcessing,
                onAccept: () => _confirmAndDecide(application, accepted: true),
                onReject: () => _confirmAndDecide(application, accepted: false),
                onTap: () => _openDetails(application, profile),
              );
            },
          ),
        );
      },
    );
  }

  void _openDetails(
    ProjectApplicationModel application,
    UserProfileModel? profile,
  ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ApplicantDetailsScreen(
          application: application,
          profile: profile,
          onDecision: (accepted) =>
              _handleDecision(application, accepted: accepted),
        ),
      ),
    );
  }
}
