import 'package:t2mna/core/shared/widgets/profile_photo_preview.dart';
import 'package:t2mna/core/shared/widgets/project_share_button.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:t2mna/core/di/service_locator.dart';
import 'package:t2mna/features/Explore/presentation/cubit/project_attachments_cubit.dart';
import 'package:t2mna/features/Explore/presentation/widgets/project_resources_section.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:toastification/toastification.dart';
import 'package:t2mna/core/constants/app_design.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/routes/routes_name.dart';
import 'package:t2mna/core/shared/project_image_resolver.dart';
import 'package:t2mna/core/shared/widgets/main_app_bar.dart';
import 'package:t2mna/core/shared/widgets/project_cover_image.dart';
import 'package:t2mna/core/shared/widgets/project_shared_components.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/features/Explore/domain/entities/explore_project_entity.dart';
import 'package:t2mna/features/Explore/presentation/cubit/explore_cubit.dart';
import 'package:t2mna/features/Explore/presentation/cubit/explore_state.dart';
import 'package:t2mna/features/Explore/presentation/pages/apply_project_screen.dart';
import 'package:t2mna/features/Explore/presentation/widgets/project_leader_card.dart';
import 'package:t2mna/features/Explore/presentation/widgets/project_open_role_card.dart';
import 'package:t2mna/features/home/domain/entities/home_summary_entity.dart';
import 'package:t2mna/features/home/presentation/views/application_details_screen.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';
import 'package:t2mna/features/profile/presentation/views/public_profile_view.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_tokens.dart';
import 'package:t2mna/core/utils/app_toast.dart';

class ProjectDetailsScreen extends StatefulWidget {
  final String projectId;
  final String? roleId;
  final ExploreCubit? cubit;
  final String? currentUserIdOverride;

  const ProjectDetailsScreen({
    super.key,
    required this.projectId,
    this.roleId,
    this.cubit,
    this.currentUserIdOverride,
  });

  @override
  State<ProjectDetailsScreen> createState() => _ProjectDetailsScreenState();
}

class _ProjectDetailsScreenState extends State<ProjectDetailsScreen> {
  bool _isChoosingApplicationRole = false;

  ExploreCubit get _cubit => widget.cubit ?? context.read<ExploreCubit>();

  String get _currentUserId {
    if (widget.currentUserIdOverride != null) {
      return widget.currentUserIdOverride!;
    }
    try {
      return FirebaseAuth.instance.currentUser?.uid ?? '';
    } catch (_) {
      return '';
    }
  }

  @override
  void initState() {
    super.initState();
    _cubit.loadProjectDetails(widget.projectId);
  }

  @override
  void didUpdateWidget(covariant ProjectDetailsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.projectId != widget.projectId) {
      _cubit.loadProjectDetails(widget.projectId);
    }
  }

  void _navigateToApply(
    BuildContext context,
    ExploreProjectEntity project,
    ExploreRoleEntity role,
  ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: _cubit,
          child: ApplyProjectScreen(project: project, role: role),
        ),
      ),
    );
  }

  Future<void> _chooseRoleAndApply(
    BuildContext context,
    ExploreProjectEntity project,
    List<ExploreRoleEntity> availableRoles,
  ) async {
    if (_isChoosingApplicationRole || availableRoles.isEmpty) return;

    setState(() => _isChoosingApplicationRole = true);
    try {
      final selectedRole = await showModalBottomSheet<ExploreRoleEntity>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        builder: (_) => _ApplicationRoleSelectionSheet(
          project: project,
          roles: availableRoles,
        ),
      );

      if (!context.mounted || selectedRole == null) return;
      _navigateToApply(context, project, selectedRole);
    } finally {
      if (mounted) setState(() => _isChoosingApplicationRole = false);
    }
  }

  Future<void> _handleOpenWorkspace(
    BuildContext context,
    ExploreProjectEntity project,
  ) async {
    final navigator = Navigator.of(context);
    final resolution = await _cubit.resolveProjectWorkspace(project.id);
    if (!context.mounted) return;

    if (resolution.status == WorkspaceAccessStatus.granted &&
        resolution.project != null) {
      await navigator.pushNamed(
        resolution.isLeader
            ? RouteNames.leaderWorkspace
            : RouteNames.developerWorkspace,
        arguments: resolution.project,
      );
      return;
    }

    AppToast.showToast(
      context: context,
      title: 'Unable to open workspace',
      description:
          resolution.message ??
          'Unable to open this project workspace right now.',
      type: ToastificationType.error,
    );
  }

  void _openApplicationDetails(
    BuildContext context,
    ExploreProjectEntity project,
  ) {
    final appId = project.userApplicationId?.trim() ?? '';
    if (appId.isEmpty) return;
    Navigator.of(context).pushNamed(
      RouteNames.applicationDetails,
      arguments: ApplicationDetailsArguments(applicationId: appId),
    );
  }

  void _openPublicProfile(BuildContext context, String userId) {
    final cleanId = userId.trim();
    if (cleanId.isEmpty) return;
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => PublicProfileView(userId: cleanId)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final horizontalPad = AppDesign.padding;

    return BlocBuilder<ExploreCubit, ExploreState>(
      bloc: _cubit,
      builder: (context, state) {
        final loaded = state is ExploreLoaded ? state : null;
        final isMatchingProject =
            loaded != null && loaded.detailProjectId == widget.projectId.trim();

        if (state is ExploreInitial ||
            !isMatchingProject ||
            loaded.detailStatus == ExploreDetailStatus.initial ||
            loaded.detailStatus == ExploreDetailStatus.loading) {
          return Scaffold(
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            extendBodyBehindAppBar: true,
            appBar: const MainAppBar(
              title: 'Project Details',
              showAction: false,
            ),
            body: TeamnaHomeBackground(
              child: MainAppBarContent(
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(horizontalPad),
                  child: const ProjectLoadingSkeleton(isDetail: true),
                ),
              ),
            ),
          );
        }

        if (loaded.detailStatus == ExploreDetailStatus.notFound) {
          return Scaffold(
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            extendBodyBehindAppBar: true,
            appBar: const MainAppBar(
              title: 'Project Details',
              showAction: false,
            ),
            body: TeamnaHomeBackground(
              child: MainAppBarContent(
                child: Center(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.all(horizontalPad),
                    child: ProjectEmptyState(
                      icon: Icons.layers_clear_outlined,
                      title: 'Project Unavailable',
                      subtitle: 'This project may have been removed, archived, or switched back to draft.',
                      actionLabel: 'Back to Explore',
                      onAction: () => Navigator.maybePop(context),
                    ),
                  ),
                ),
              ),
            ),
          );
        }

        if (loaded.detailStatus == ExploreDetailStatus.error ||
            loaded.detailProject == null ||
            loaded.detailProject!.id != widget.projectId.trim()) {
          return Scaffold(
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            extendBodyBehindAppBar: true,
            appBar: const MainAppBar(
              title: 'Project Details',
              showAction: false,
            ),
            body: TeamnaHomeBackground(
              child: MainAppBarContent(
                child: Center(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.all(horizontalPad),
                    child: ProjectErrorState(
                      title: 'Could Not Load Project',
                      message:
                          loaded.detailErrorMessage ??
                          'Unable to load this project right now.',
                      onRetry: () =>
                          _cubit.loadProjectDetails(widget.projectId),
                    ),
                  ),
                ),
              ),
            ),
          );
        }

        final project = loaded.detailProject!;
        final ctaAction = project.resolveCtaAction(_currentUserId);
        final availableRoles = project.openRoles
            .where((role) => !role.filled && role.remainingSeats > 0)
            .toList(growable: false);
        final requestedRole = widget.roleId == null
            ? null
            : project.openRoles
                  .where((role) => role.id == widget.roleId)
                  .firstOrNull;
        final roleAvailable =
            requestedRole != null &&
            availableRoles.contains(requestedRole) &&
            project.isOpenForApplications;
        final displayedCta =
            widget.roleId != null &&
                !roleAvailable &&
                ctaAction == ExploreCtaAction.applyNow
            ? ExploreCtaAction.applicationsClosed
            : widget.roleId == null &&
                  availableRoles.isEmpty &&
                  ctaAction == ExploreCtaAction.applyNow
            ? ExploreCtaAction.applicationsClosed
            : ctaAction;

        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          body: TeamnaHomeBackground(
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: _ProjectDetailCoverHeader(
                    project: project,
                    onBack: () => Navigator.maybePop(context),
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPad,
                    16.h,
                    horizontalPad,
                    28.h,
                  ),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      if (widget.roleId != null) ...[
                        ProjectEmptyState(
                          icon: roleAvailable
                              ? Icons.work_outline_rounded
                              : Icons.info_outline_rounded,
                          title: roleAvailable
                              ? requestedRole.title
                              : 'Shared role unavailable',
                          subtitle: roleAvailable
                              ? 'Review this position before applying.'
                              : 'This position may have been removed, filled, or closed. You can still review the project.',
                        ),
                        SizedBox(height: 12.h),
                      ],
                      // 2. Project Identity
                      Wrap(
                        spacing: 8.w,
                        runSpacing: 8.h,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          ProjectDomainBadge(domain: project.category),
                          ProjectStatusBadge.status(
                            project.status,
                            isAccepting: project.isOpenForApplications,
                          ),
                          if (project.stage.trim().isNotEmpty)
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 10.w,
                                vertical: 4.5.h,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFEFE2),
                                borderRadius: BorderRadius.circular(
                                  AppSizes.radiusRound,
                                ),
                              ),
                              child: Text(
                                project.stage,
                                style: TextStyles.caption2.copyWith(
                                  fontFamily: AppFonts.Poppins,
                                  color: AppColors.orangeColor,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 10.5.sp,
                                ),
                              ),
                            ),
                        ],
                      ),
                      SizedBox(height: 12.h),
                      Text(
                        project.title,
                        style: TextStyles.headline1.copyWith(
                          fontFamily: AppFonts.Poppins,
                          color: Theme.of(context).colorScheme.onSurface,
                          fontWeight: FontWeight.w700,
                          fontSize: 24.sp,
                          height: 1.2,
                        ),
                      ),
                      SizedBox(height: 14.h),
                      ProjectLeaderCard(
                        leaderName: project.leader,
                        commitment: project.commitment,
                        verified: project.verified,
                        photoUrl: project.leaderPhotoUrl,
                        roleLabel: project.leaderRole.isNotEmpty
                            ? project.leaderRole
                            : 'Project Creator',
                        onTap: project.ownerId.isNotEmpty
                            ? () => _openPublicProfile(context, project.ownerId)
                            : null,
                      ),
                      SizedBox(height: 18.h),

                      // 3. Project Overview
                      _DetailSection(
                        title: 'Project Overview',
                        child: Text(
                          project.description.trim().isNotEmpty
                              ? project.description.trim()
                              : 'No overview description has been added yet.',
                          style: TextStyles.caption.copyWith(
                            fontFamily: AppFonts.Poppins,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                            fontSize: 13.5.sp,
                            height: 1.55,
                          ),
                        ),
                      ),
                      SizedBox(height: 16.h),

                      // Project Resources
                      BlocProvider<ProjectAttachmentsCubit>(
                        create: (_) =>
                            sl<ProjectAttachmentsCubit>()
                              ..watchAttachments(project.id),
                        child: ProjectResourcesSection(
                          projectId: project.id,
                          canManage:
                              project.ownerId.isNotEmpty &&
                              project.ownerId == _currentUserId,
                        ),
                      ),
                      SizedBox(height: 16.h),

                      // 4. About the Project (real metadata only)
                      _DetailSection(
                        title: 'About the Project',
                        child: Column(
                          children: [
                            _InfoTileRow(
                              icon: Icons.category_outlined,
                              label: 'Domain',
                              value: ProjectImageResolver.displayDomainLabel(
                                project.category,
                              ),
                            ),
                            if (project.terms.trim().isNotEmpty) ...[
                              SizedBox(height: 10.h),
                              _InfoTileRow(
                                icon: Icons.handshake_outlined,
                                label: 'Collaboration Terms',
                                value: project.terms,
                              ),
                            ],
                            SizedBox(height: 10.h),
                            _InfoTileRow(
                              icon: Icons.public_rounded,
                              label: 'Work Mode',
                              value: project.isRemote
                                  ? 'Remote'
                                  : 'On-site / Hybrid',
                            ),
                            if (project.createdAt != null) ...[
                              SizedBox(height: 10.h),
                              _InfoTileRow(
                                icon: Icons.calendar_today_outlined,
                                label: 'Published',
                                value: WorkspaceTokens.formatShortDate(
                                  project.createdAt!,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),

                      // 5. Skills and Technologies
                      if (project.stack.isNotEmpty) ...[
                        SizedBox(height: 16.h),
                        _DetailSection(
                          title: 'Skills & Technologies',
                          child: ProjectTechnologyChips(
                            technologies: project.stack,
                            maxVisible: 20,
                          ),
                        ),
                      ],

                      // 6. Required Positions
                      SizedBox(height: 16.h),
                      _DetailSectionHeader(
                        title: 'Required Positions',
                        trailing: project.resolvedOpenSeats > 0
                            ? '${project.resolvedOpenSeats} open'
                            : null,
                      ),
                      SizedBox(height: 10.h),
                      ...project.openRoles.map(
                        (role) => Padding(
                          padding: EdgeInsets.only(bottom: 10.h),
                          child: ProjectOpenRoleCard(
                            role: role,
                            canApply:
                                displayedCta == ExploreCtaAction.applyNow &&
                                (widget.roleId == null ||
                                    role.id == widget.roleId) &&
                                !role.filled,
                            onApplyTap:
                                displayedCta == ExploreCtaAction.applyNow &&
                                    (widget.roleId == null ||
                                        role.id == widget.roleId) &&
                                    !role.filled
                                ? () => _navigateToApply(context, project, role)
                                : null,
                          ),
                        ),
                      ),

                      // 7. Team Members
                      SizedBox(height: 8.h),
                      _DetailSection(
                        title: 'Team Members',
                        trailing: '${project.members}/${project.totalMembers}',
                        child: project.teamMembers.isNotEmpty
                            ? Column(
                                children: project.teamMembers
                                    .map(
                                      (member) => _TeamMemberRow(
                                        member: member,
                                        onTap: () => _openPublicProfile(
                                          context,
                                          member.userId,
                                        ),
                                      ),
                                    )
                                    .toList(),
                              )
                            : Row(
                                children: [
                                  Container(
                                    width: 40.w,
                                    height: 40.w,
                                    decoration: BoxDecoration(
                                      color: AppColors.lightPurpleColor,
                                      borderRadius: BorderRadius.circular(12.r),
                                    ),
                                    child: Icon(
                                      Icons.groups_outlined,
                                      color: AppColors.primaryColor,
                                      size: 20.sp,
                                    ),
                                  ),
                                  SizedBox(width: 12.w),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${project.members} active member${project.members == 1 ? '' : 's'} · ${project.resolvedOpenSeats} open seat${project.resolvedOpenSeats == 1 ? '' : 's'}',
                                          style: TextStyles.caption.copyWith(
                                            fontFamily: AppFonts.Poppins,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurface,
                                            fontWeight: FontWeight.w600,
                                            fontSize: 13.sp,
                                          ),
                                        ),
                                        SizedBox(height: 2.h),
                                        Text(
                                          'Full team roster is visible once you join this workspace.',
                                          style: TextStyles.caption2.copyWith(
                                            fontFamily: AppFonts.Poppins,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurfaceVariant,
                                            fontSize: 11.5.sp,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                      ),

                      // 8. Project Commitment
                      SizedBox(height: 16.h),
                      _DetailSection(
                        title: 'Project Commitment',
                        child: Column(
                          children: [
                            _InfoTileRow(
                              icon: Icons.schedule_rounded,
                              label: 'Time Commitment',
                              value: project.weeklyHours != null
                                  ? '${project.weeklyHours} hours / week'
                                  : project.commitment,
                            ),
                            if (project.durationWeeks != null) ...[
                              SizedBox(height: 10.h),
                              _InfoTileRow(
                                icon: Icons.timelapse_rounded,
                                label: 'Target Duration',
                                value: '${project.durationWeeks} weeks',
                              ),
                            ],
                            SizedBox(height: 10.h),
                            _InfoTileRow(
                              icon: Icons.swap_horiz_rounded,
                              label: 'Exit Handoff Policy',
                              value: project.requireExitHandoff
                                  ? 'Structured handoff required'
                                  : 'Optional handoff',
                            ),
                          ],
                        ),
                      ),
                    ]),
                  ),
                ),
              ],
            ),
          ),

          // 9. Sticky Bottom Application CTA
          bottomNavigationBar: _StickyProjectCtaBar(
            ctaAction: displayedCta,
            project: project,
            isBusy: loaded.isResolvingWorkspace,
            onApply: requestedRole != null
                ? () => _navigateToApply(context, project, requestedRole)
                : () => _chooseRoleAndApply(context, project, availableRoles),
            onManageProject: () => _handleOpenWorkspace(context, project),
            onOpenWorkspace: () => _handleOpenWorkspace(context, project),
            onViewApplication: (project.userApplicationId ?? '').isNotEmpty
                ? () => _openApplicationDetails(context, project)
                : null,
          ),
        );
      },
    );
  }
}

class _ApplicationRoleSelectionSheet extends StatelessWidget {
  const _ApplicationRoleSelectionSheet({
    required this.project,
    required this.roles,
  });

  final ExploreProjectEntity project;
  final List<ExploreRoleEntity> roles;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * .78,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(18.w, 10.h, 18.w, 12.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: colors.onSurfaceVariant.withValues(alpha: .35),
                    borderRadius: BorderRadius.circular(4.r),
                  ),
                ),
              ),
              SizedBox(height: 16.h),
              Text(
                isRtl
                    ? 'اختر الدور الذي تريد التقديم إليه'
                    : 'Choose a role to apply for',
                style: TextStyles.title2.copyWith(
                  fontFamily: AppFonts.Poppins,
                  color: colors.onSurface,
                  fontWeight: FontWeight.w700,
                  fontSize: 18.sp,
                ),
              ),
              SizedBox(height: 4.h),
              Text(
                isRtl
                    ? 'اختر دورًا في ${project.title} للمتابعة إلى الطلب.'
                    : 'Select a position at ${project.title} to continue to the application.',
                style: TextStyles.caption.copyWith(
                  fontFamily: AppFonts.Poppins,
                  color: colors.onSurfaceVariant,
                  fontSize: 12.sp,
                ),
              ),
              SizedBox(height: 12.h),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: roles.length,
                  separatorBuilder: (_, _) => SizedBox(height: 6.h),
                  itemBuilder: (context, index) {
                    final role = roles[index];
                    final subtitle = role.subtitle.trim().isNotEmpty
                        ? role.subtitle.trim()
                        : '${role.commitment} · ${role.remainingSeats} ${isRtl ? 'مقاعد متاحة' : (role.remainingSeats == 1 ? 'seat open' : 'seats open')}';

                    return Material(
                      color: colors.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(14.r),
                      child: ListTile(
                        key: ValueKey('apply-role-${role.title}'),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14.r),
                        ),
                        leading: CircleAvatar(
                          backgroundColor: AppColors.primaryColor.withValues(
                            alpha: .10,
                          ),
                          child: Icon(
                            Icons.work_outline_rounded,
                            color: AppColors.primaryColor,
                            size: 20.sp,
                          ),
                        ),
                        title: Text(
                          role.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyles.body.copyWith(
                            fontFamily: AppFonts.Poppins,
                            color: colors.onSurface,
                            fontWeight: FontWeight.w600,
                            fontSize: 13.sp,
                          ),
                        ),
                        subtitle: Text(
                          subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyles.caption2.copyWith(
                            fontFamily: AppFonts.Poppins,
                            color: colors.onSurfaceVariant,
                            fontSize: 11.sp,
                          ),
                        ),
                        trailing: Icon(
                          isRtl
                              ? Icons.chevron_left_rounded
                              : Icons.chevron_right_rounded,
                          color: colors.onSurfaceVariant,
                        ),
                        onTap: () => Navigator.of(context).pop(role),
                      ),
                    );
                  },
                ),
              ),
              SizedBox(height: 8.h),
              TextButton(
                onPressed: () => Navigator.of(context).maybePop(),
                child: Text(isRtl ? 'إلغاء' : 'Cancel'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProjectDetailCoverHeader extends StatelessWidget {
  const _ProjectDetailCoverHeader({
    required this.project,
    required this.onBack,
  });

  final ExploreProjectEntity project;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.paddingOf(context).top;
    return Stack(
      children: [
        ProjectCoverImage(
          imageUrl: project.imageUrl,
          domain: project.category,
          projectTitle: project.title,
          height: 240.h + topPad,
          width: double.infinity,
          semanticLabel: '${project.title} project cover',
          overlayGradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.black.withValues(alpha: 0.42),
              Colors.transparent,
              (Theme.of(context).brightness == Brightness.dark
                      ? context.appColors.background
                      : AppColors.backgroundColor)
                  .withValues(alpha: 0.92),
            ],
            stops: const [0.0, 0.55, 1.0],
          ),
        ),
        PositionedDirectional(
          top: topPad + 10.h,
          start: AppDesign.padding,
          child: Material(
            color: AppColors.whiteColor.withValues(alpha: 0.92),
            shape: const CircleBorder(),
            child: InkWell(
              onTap: onBack,
              customBorder: const CircleBorder(),
              child: SizedBox(
                width: 42.w,
                height: 42.w,
                child: Icon(
                  Icons.arrow_back_rounded,
                  color: AppColors.primaryColor,
                  size: 20.sp,
                ),
              ),
            ),
          ),
        ),
        PositionedDirectional(
          top: topPad + 10.h,
          end: AppDesign.padding,
          child: ProjectShareButton(
            id: project.id,
            name: project.title,
            description: project.description,
          ),
        ),
        PositionedDirectional(
          bottom: 14.h,
          start: AppDesign.padding,
          end: AppDesign.padding,
          child: Row(
            children: [
              ProjectDomainBadge(
                domain: project.category,
                frosted: true,
                compact: true,
              ),
              const Spacer(),
              if (project.resolvedOpenSeats > 0)
                ProjectStatusBadge.openSeats(project.resolvedOpenSeats),
            ],
          ),
        ),
      ],
    );
  }
}

class _DetailSection extends StatelessWidget {
  const _DetailSection({
    required this.title,
    required this.child,
    this.trailing,
  });

  final String title;
  final Widget child;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: semantic.card,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: semantic.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryColor.withValues(alpha: 0.04),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _DetailSectionHeader(title: title, trailing: trailing),
          SizedBox(height: 10.h),
          child,
        ],
      ),
    );
  }
}

class _DetailSectionHeader extends StatelessWidget {
  const _DetailSectionHeader({required this.title, this.trailing});

  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyles.body.copyWith(
              fontFamily: AppFonts.Poppins,
              color: Theme.of(context).colorScheme.onSurface,
              fontWeight: FontWeight.w700,
              fontSize: 15.5.sp,
            ),
          ),
        ),
        if (trailing != null)
          Container(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 3.h),
            decoration: BoxDecoration(
              color: AppColors.lightPurpleColor,
              borderRadius: BorderRadius.circular(AppSizes.radiusRound),
            ),
            child: Text(
              trailing!,
              style: TextStyles.caption2.copyWith(
                fontFamily: AppFonts.Poppins,
                color: AppColors.primaryColor,
                fontWeight: FontWeight.w600,
                fontSize: 11.sp,
              ),
            ),
          ),
      ],
    );
  }
}

class _InfoTileRow extends StatelessWidget {
  const _InfoTileRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 34.w,
          height: 34.w,
          decoration: BoxDecoration(
            color: AppColors.lightPurpleColor,
            borderRadius: BorderRadius.circular(10.r),
          ),
          child: Icon(icon, size: 17.sp, color: AppColors.primaryColor),
        ),
        SizedBox(width: 10.w),
        Expanded(
          child: Text(
            label,
            style: TextStyles.caption2.copyWith(
              fontFamily: AppFonts.Poppins,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 12.sp,
            ),
          ),
        ),
        SizedBox(width: 8.w),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyles.caption2.copyWith(
              fontFamily: AppFonts.Poppins,
              color: Theme.of(context).colorScheme.onSurface,
              fontWeight: FontWeight.w600,
              fontSize: 12.sp,
            ),
          ),
        ),
      ],
    );
  }
}

class _TeamMemberRow extends StatelessWidget {
  const _TeamMemberRow({required this.member, required this.onTap});

  final ExploreTeamMemberEntity member;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final validPhoto = ProjectImageResolver.sanitizeNetworkUrl(member.photoUrl);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12.r),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 6.h),
        child: Row(
          children: [
            ProfilePhotoPreview(
              photoUrl: validPhoto ?? '',
              child: Container(
                width: 38.w,
                height: 38.w,
                decoration: BoxDecoration(
                  color: member.isLeader
                      ? AppColors.primaryColor
                      : AppColors.lightPurpleColor,
                  shape: BoxShape.circle,
                ),
                clipBehavior: Clip.antiAlias,
                alignment: Alignment.center,
                child: validPhoto != null
                    ? CachedNetworkImage(
                        imageUrl: validPhoto,
                        fit: BoxFit.cover,
                        width: 38.w,
                        height: 38.w,
                        errorWidget: (_, _, _) => Text(
                          member.initials,
                          style: TextStyles.caption2.copyWith(
                            color: member.isLeader
                                ? AppColors.whiteColor
                                : AppColors.primaryColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      )
                    : Text(
                        member.initials,
                        style: TextStyles.caption2.copyWith(
                          color: member.isLeader
                              ? AppColors.whiteColor
                              : AppColors.primaryColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    member.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyles.caption.copyWith(
                      fontFamily: AppFonts.Poppins,
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.w600,
                      fontSize: 13.sp,
                    ),
                  ),
                  Text(
                    member.isLeader
                        ? 'Leader'
                        : member.isCoLeader
                        ? 'Co-leader · ${member.role}'
                        : member.role,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyles.caption2.copyWith(
                      fontFamily: AppFonts.Poppins,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: 11.sp,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: 18.sp,
              color: AppColors.blurcl,
            ),
          ],
        ),
      ),
    );
  }
}

class _StickyProjectCtaBar extends StatelessWidget {
  const _StickyProjectCtaBar({
    required this.ctaAction,
    required this.project,
    required this.isBusy,
    required this.onApply,
    required this.onManageProject,
    required this.onOpenWorkspace,
    this.onViewApplication,
  });

  final ExploreCtaAction ctaAction;
  final ExploreProjectEntity project;
  final bool isBusy;
  final VoidCallback onApply;
  final VoidCallback onManageProject;
  final VoidCallback onOpenWorkspace;
  final VoidCallback? onViewApplication;

  @override
  Widget build(BuildContext context) {
    final String label;
    final IconData icon;
    final Color bgColor;
    final Color fgColor;
    final VoidCallback? onPressed;
    final String? helperText;

    switch (ctaAction) {
      case ExploreCtaAction.manageProject:
        label = 'Manage Project';
        icon = Icons.space_dashboard_outlined;
        bgColor = AppColors.primaryColor;
        fgColor = AppColors.whiteColor;
        onPressed = onManageProject;
        helperText = 'You own this project';
      case ExploreCtaAction.openWorkspace:
        label = 'Open Workspace';
        icon = Icons.layers_outlined;
        bgColor = AppColors.greenColor;
        fgColor = AppColors.whiteColor;
        onPressed = onOpenWorkspace;
        helperText = project.isCurrentUserMember
            ? 'You are an active member'
            : 'Your application was accepted';
      case ExploreCtaAction.applicationPending:
        label = 'Application Pending';
        icon = Icons.schedule_rounded;
        bgColor = const Color(0xFFB45309);
        fgColor = AppColors.whiteColor;
        onPressed = onViewApplication;
        helperText = onViewApplication != null
            ? 'Waiting for leader review · Tap to view status'
            : 'Waiting for leader review';
      case ExploreCtaAction.applicationReviewed:
        label = 'Application Reviewed';
        icon = Icons.fact_check_outlined;
        bgColor = AppColors.lightPrimaryColor;
        fgColor = AppColors.whiteColor;
        onPressed = onViewApplication;
        helperText = onViewApplication != null
            ? 'Tap to view review details'
            : 'Your application was reviewed';
      case ExploreCtaAction.applicationsClosed:
        label = 'Applications Closed';
        icon = Icons.lock_outline_rounded;
        bgColor = AppColors.greyColor;
        fgColor = AppColors.whiteColor;
        onPressed = null;
        helperText = 'This project is not currently accepting applications';
      case ExploreCtaAction.applyNow:
        label = 'Apply Now';
        icon = Icons.rocket_launch_outlined;
        bgColor = AppColors.orangeColor;
        fgColor = AppColors.whiteColor;
        onPressed = onApply;
        helperText = null;
    }

    final semantic = context.appColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: isDark
            ? semantic.elevatedSurface
            : AppColors.whiteColor.withValues(alpha: 0.96),
        border: Border(
          top: BorderSide(color: semantic.border),
        ),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: AppColors.primaryColor.withValues(alpha: 0.06),
                  blurRadius: 16,
                  offset: const Offset(0, -4),
                ),
              ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            AppDesign.padding,
            10.h,
            AppDesign.padding,
            12.h,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (helperText != null) ...[
                Text(
                  helperText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyles.caption2.copyWith(
                    fontFamily: AppFonts.Poppins,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                    fontSize: 11.5.sp,
                  ),
                ),
                SizedBox(height: 6.h),
              ],
              PrimaryProjectActionButton(
                label: label,
                icon: icon,
                isLoading: isBusy,
                backgroundColor: bgColor,
                foregroundColor: fgColor,
                onPressed: onPressed,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Resolves a project by [projectId] and renders [ProjectDetailsScreen].
/// Home uses this entry point so lightweight Home previews always load full
/// authoritative details and application/membership state.
class ExploreProjectDetailsLoader extends StatelessWidget {
  const ExploreProjectDetailsLoader({
    super.key,
    required this.projectId,
    this.roleId,
  });

  final String projectId;
  final String? roleId;

  @override
  Widget build(BuildContext context) {
    return ProjectDetailsScreen(projectId: projectId, roleId: roleId);
  }
}
