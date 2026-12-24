import 'package:flutter/material.dart';
import 'package:toastification/toastification.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_design.dart';
import 'package:t2mna/core/shared/widgets/main_app_bar.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/routes/routes_name.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/Explore/presentation/pages/project_screen.dart';
import 'package:t2mna/features/home/domain/entities/home_summary_entity.dart';
import 'package:t2mna/features/home/presentation/cubit/application_detail_cubit.dart';
import 'package:t2mna/features/home/presentation/cubit/application_detail_state.dart';
import 'package:t2mna/features/home/presentation/widgets/home_design_tokens.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_badges.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_buttons.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_states.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_surface.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_tokens.dart';
import 'package:t2mna/core/utils/app_toast.dart';

class ApplicationDetailsArguments {
  const ApplicationDetailsArguments({
    required this.applicationId,
    this.initialApplication,
  });

  final String applicationId;
  final HomeApplicationItem? initialApplication;
}

class ApplicationDetailsScreen extends StatefulWidget {
  const ApplicationDetailsScreen({
    super.key,
    required this.applicationId,
    this.initialApplication,
  });

  final String applicationId;
  final HomeApplicationItem? initialApplication;

  @override
  State<ApplicationDetailsScreen> createState() =>
      _ApplicationDetailsScreenState();
}

class _ApplicationDetailsScreenState extends State<ApplicationDetailsScreen> {
  @override
  void initState() {
    super.initState();
    context.read<ApplicationDetailCubit>().watchApplication(
      widget.applicationId,
      initialItem: widget.initialApplication,
    );
  }

  Future<void> _handleOpenWorkspace(BuildContext context) async {
    final cubit = context.read<ApplicationDetailCubit>();
    final navigator = Navigator.of(context);
    final resolution = await cubit.openWorkspace();
    if (!context.mounted || resolution == null) return;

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
      title: 'Something went wrong',
      description:
          resolution.message ??
          'Workspace could not be opened for this application.',
      type: ToastificationType.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        iconTheme: const IconThemeData(color: AppColors.primaryColor),
        title: Text(
          'Application Details',
          style: TextStyles.subtitle.copyWith(
            fontFamily: AppFonts.Poppins,
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: TeamnaHomeBackground(
        child: MainAppBarContent(
          toolbarHeight: kToolbarHeight,
          child: BlocBuilder<ApplicationDetailCubit, ApplicationDetailState>(
            builder: (context, state) {
              if (state is ApplicationDetailInitial ||
                  state is ApplicationDetailLoading) {
                return Padding(
                  padding: EdgeInsets.all(AppDesign.padding),
                  child: const WorkspaceLoadingSkeleton(itemCount: 3),
                );
              }

              if (state is ApplicationDetailError) {
                return Padding(
                  padding: EdgeInsets.all(AppDesign.padding),
                  child: Center(
                    child: WorkspaceErrorState(
                      title: 'Could Not Load Application',
                      message: state.message,
                      onRetry: () =>
                          context.read<ApplicationDetailCubit>().retry(),
                    ),
                  ),
                );
              }

              if (state is ApplicationDetailNotFound) {
                return Padding(
                  padding: EdgeInsets.all(AppDesign.padding),
                  child: Center(
                    child: WorkspaceEmptyState(
                      icon: Icons.description_outlined,
                      title: 'Application Not Found',
                      subtitle: 'This application may have been removed or belongs to another account.',
                      actionLabel: 'Back to Home',
                      onAction: () => Navigator.of(context).pop(),
                    ),
                  ),
                );
              }

              final loaded = state as ApplicationDetailLoaded;
              final app = loaded.application;

              return SafeArea(
                top: false,
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    AppDesign.padding,
                    8.h,
                    AppDesign.padding,
                    28.h,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _StatusHeroBanner(app: app),
                      SizedBox(height: 14.h),
                      _ProjectIdentityCard(app: app),
                      SizedBox(height: 14.h),
                      _ApplicationTimelineCard(app: app),
                      SizedBox(height: 14.h),
                      _SubmissionDetailsCard(app: app),
                      if (app.status != HomeApplicationStatus.pending) ...[
                        SizedBox(height: 14.h),
                        _LeaderFeedbackCard(app: app),
                      ],
                      SizedBox(height: 18.h),
                      _ContextualActionCard(
                        app: app,
                        isCheckingWorkspace: loaded.isCheckingWorkspace,
                        workspaceMessage: loaded.workspaceMessage,
                        onOpenWorkspace: () => _handleOpenWorkspace(context),
                        onBrowseProjects: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const ProjectScreen(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _StatusHeroBanner extends StatelessWidget {
  const _StatusHeroBanner({required this.app});

  final HomeApplicationItem app;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final style = HomeDesignTokens.applicationStatusColors(app.status);
    final appliedDateText = app.createdAt != null
        ? WorkspaceTokens.formatShortDate(app.createdAt!)
        : 'Date unavailable';

    return WorkspaceSurface(
      color: isDark
          ? style.fg.withValues(alpha: 0.16)
          : style.bg.withValues(alpha: 0.55),
      borderColor: isDark
          ? style.fg.withValues(alpha: 0.38)
          : style.border,
      elevated: false,
      padding: EdgeInsets.all(16.w),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42.w,
            height: 42.w,
            decoration: BoxDecoration(
              color: isDark ? style.fg.withValues(alpha: 0.22) : style.bg,
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(
                color: isDark
                    ? style.fg.withValues(alpha: 0.42)
                    : style.border,
              ),
            ),
            child: Icon(style.icon, color: style.fg, size: 22.sp),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        app.statusLabel,
                        style: WorkspaceTokens.cardTitleStyle(
                          context: context,
                          color: style.fg,
                          fontSize: 16.sp,
                        ),
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Text(
                      '· $appliedDateText',
                      style: WorkspaceTokens.captionStyle(
                        context: context,
                        color: style.fg.withValues(alpha: 0.85),
                        fontSize: 11.5.sp,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 4.h),
                Text(
                  app.statusExplanation,
                  style: WorkspaceTokens.bodyStyle(
                    context: context,
                    color: Theme.of(context).colorScheme.onSurface,
                    fontSize: 12.5.sp,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProjectIdentityCard extends StatelessWidget {
  const _ProjectIdentityCard({required this.app});

  final HomeApplicationItem app;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final semantic = context.appColors;
    return WorkspaceSurface(
      padding: EdgeInsets.all(16.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              HomeProjectIdentityAvatar(
                projectName: app.projectName,
                imageUrl: app.projectImageUrl,
                domain: app.projectDomain,
                size: 54.w,
                highlighted: app.status == HomeApplicationStatus.accepted,
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      app.projectName,
                      style: WorkspaceTokens.cardTitleStyle(
                        context: context,
                        fontSize: 16.sp,
                      ),
                    ),
                    SizedBox(height: 4.h),
                    Wrap(
                      spacing: 6.w,
                      runSpacing: 4.h,
                      children: [
                        WorkspaceTagPill(
                          label: app.roleTitle,
                          icon: Icons.badge_outlined,
                        ),
                        if (app.projectDomain.isNotEmpty)
                          WorkspaceTagPill(
                            label: WorkspaceTokens.formatLabel(
                              app.projectDomain,
                            ),
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                            backgroundColor: isDark
                                ? semantic.elevatedSurface
                                : WorkspaceTokens.softSlate,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (app.projectDescription.isNotEmpty) ...[
            SizedBox(height: 12.h),
            Text(
              app.projectDescription,
              style: WorkspaceTokens.bodyStyle(
                context: context,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 12.5.sp,
              ),
            ),
          ],
          if (app.projectTechStack.isNotEmpty) ...[
            SizedBox(height: 12.h),
            Wrap(
              spacing: 6.w,
              runSpacing: 6.h,
              children: app.projectTechStack
                  .take(6)
                  .map(
                    (tech) => WorkspaceTagPill(
                      label: tech,
                      color: isDark ? Colors.white : AppColors.primaryColor,
                      backgroundColor: isDark
                          ? semantic.selectedSurface
                          : AppColors.lightPurpleColor.withValues(alpha: 0.7),
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }
}

class _ApplicationTimelineCard extends StatelessWidget {
  const _ApplicationTimelineCard({required this.app});

  final HomeApplicationItem app;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isPending = app.status == HomeApplicationStatus.pending;
    final decisionColor = HomeDesignTokens.applicationStatusColors(app.status);

    return WorkspaceSurface(
      padding: EdgeInsets.all(16.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Application Timeline',
            style: WorkspaceTokens.cardTitleStyle(
              context: context,
              fontSize: 14.5.sp,
            ),
          ),
          SizedBox(height: 12.h),
          _TimelineRow(
            icon: Icons.send_rounded,
            color: AppColors.primaryColor,
            bgColor: isDark
                ? context.appColors.selectedSurface
                : AppColors.lightPurpleColor,
            title: 'Application Submitted',
            subtitle: 'Applied for ${app.roleTitle}',
            timestampText: app.createdAt != null
                ? HomeDesignTokens.formatDateTime(app.createdAt!)
                : 'Submission timestamp unavailable',
            showConnector: true,
          ),
          _TimelineRow(
            icon: isPending ? Icons.hourglass_top_rounded : decisionColor.icon,
            color: decisionColor.fg,
            bgColor: isDark
                ? decisionColor.fg.withValues(alpha: 0.18)
                : decisionColor.bg,
            title: isPending ? 'Under Review' : 'Decision: ${app.statusLabel}',
            subtitle: isPending
                ? 'Awaiting response from the project leader'
                : app.statusExplanation,
            timestampText: isPending
                ? 'In progress'
                : (app.reviewedAt != null
                      ? HomeDesignTokens.formatDateTime(app.reviewedAt!)
                      : 'Review timestamp not recorded'),
            showConnector: false,
          ),
        ],
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.icon,
    required this.color,
    required this.bgColor,
    required this.title,
    required this.subtitle,
    required this.timestampText,
    required this.showConnector,
  });

  final IconData icon;
  final Color color;
  final Color bgColor;
  final String title;
  final String subtitle;
  final String timestampText;
  final bool showConnector;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 30.w,
                height: 30.w,
                decoration: BoxDecoration(
                  color: bgColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 15.sp, color: color),
              ),
              if (showConnector)
                Expanded(
                  child: Container(
                    width: 2,
                    margin: EdgeInsets.symmetric(vertical: 4.h),
                    color: AppColors.bordercl,
                  ),
                ),
            ],
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: showConnector ? 14.h : 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: WorkspaceTokens.cardTitleStyle(
                      context: context,
                      fontSize: 13.5.sp,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    subtitle,
                    style: WorkspaceTokens.captionStyle(
                      context: context,
                      fontSize: 11.5.sp,
                    ),
                  ),
                  SizedBox(height: 3.h),
                  Text(
                    timestampText,
                    style: WorkspaceTokens.captionStyle(
                      context: context,
                      color: AppColors.primaryColor,
                      fontWeight: FontWeight.w600,
                      fontSize: 11.sp,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SubmissionDetailsCard extends StatelessWidget {
  const _SubmissionDetailsCard({required this.app});

  final HomeApplicationItem app;

  @override
  Widget build(BuildContext context) {
    return WorkspaceSurface(
      padding: EdgeInsets.all(16.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Your Submission',
            style: WorkspaceTokens.cardTitleStyle(
              context: context,
              fontSize: 14.5.sp,
            ),
          ),
          SizedBox(height: 12.h),
          _DetailBlock(label: 'Applied Role', value: app.roleTitle),
          Divider(color: AppColors.bordercl, height: 20.h),
          _DetailBlock(
            label: 'Submitted Pitch',
            value: app.pitch.isNotEmpty
                ? app.pitch
                : 'No pitch text was submitted.',
          ),
          Divider(color: AppColors.bordercl, height: 20.h),
          _DetailBlock(label: 'Availability', value: app.formattedAvailability),
          Divider(color: AppColors.bordercl, height: 20.h),
          Text(
            'Portfolio Links',
            style: WorkspaceTokens.captionStyle(
              context: context,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
              fontSize: 11.5.sp,
            ),
          ),
          SizedBox(height: 6.h),
          if (app.portfolioLinks.isEmpty)
            Text(
              'No portfolio links provided.',
              style: WorkspaceTokens.bodyStyle(
                context: context,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 12.5.sp,
              ),
            )
          else
            Column(
              children: app.portfolioLinks.map((link) {
                return Padding(
                  padding: EdgeInsets.only(bottom: 6.h),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10.r),
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: link));
                      AppToast.showToast(
                        context: context,
                        title: 'Completed successfully',
                        description: 'Portfolio link copied to clipboard',
                        type: ToastificationType.success,
                      );
                    },
                    child: Container(
                      width: double.infinity,
                      padding: EdgeInsets.symmetric(
                        horizontal: 11.w,
                        vertical: 9.h,
                      ),
                      decoration: BoxDecoration(
                        color: WorkspaceTokens.softSurfaceTint,
                        borderRadius: BorderRadius.circular(10.r),
                        border: Border.all(color: AppColors.bordercl),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.link_rounded,
                            size: 16.sp,
                            color: AppColors.primaryColor,
                          ),
                          SizedBox(width: 8.w),
                          Expanded(
                            child: Text(
                              link,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: WorkspaceTokens.captionStyle(
                                context: context,
                                color: AppColors.primaryColor,
                                fontWeight: FontWeight.w600,
                                fontSize: 12.sp,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.copy_rounded,
                            size: 14.sp,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }
}

class _DetailBlock extends StatelessWidget {
  const _DetailBlock({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: WorkspaceTokens.captionStyle(
            context: context,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w600,
            fontSize: 11.5.sp,
          ),
        ),
        SizedBox(height: 4.h),
        Text(
          value,
          style: WorkspaceTokens.bodyStyle(
            context: context,
            color: Theme.of(context).colorScheme.onSurface,
            fontSize: 13.sp,
          ),
        ),
      ],
    );
  }
}

class _LeaderFeedbackCard extends StatelessWidget {
  const _LeaderFeedbackCard({required this.app});

  final HomeApplicationItem app;

  @override
  Widget build(BuildContext context) {
    final hasFeedback =
        app.leaderFeedback != null && app.leaderFeedback!.trim().isNotEmpty;

    return WorkspaceSurface(
      padding: EdgeInsets.all(16.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.rate_review_outlined,
                size: 17.sp,
                color: AppColors.primaryColor,
              ),
              SizedBox(width: 7.w),
              Text(
                'Leader Feedback',
                style: WorkspaceTokens.cardTitleStyle(
                  context: context,
                  fontSize: 14.5.sp,
                ),
              ),
            ],
          ),
          SizedBox(height: 8.h),
          Text(
            hasFeedback
                ? app.leaderFeedback!
                : 'No written feedback was included with this decision.',
            style: WorkspaceTokens.bodyStyle(
              context: context,
              color: hasFeedback
                  ? context.appColors.textPrimary
                  : context.appColors.textSecondary,
              fontSize: 12.5.sp,
            ),
          ),
        ],
      ),
    );
  }
}

class _ContextualActionCard extends StatelessWidget {
  const _ContextualActionCard({
    required this.app,
    required this.isCheckingWorkspace,
    required this.workspaceMessage,
    required this.onOpenWorkspace,
    required this.onBrowseProjects,
  });

  final HomeApplicationItem app;
  final bool isCheckingWorkspace;
  final String? workspaceMessage;
  final VoidCallback onOpenWorkspace;
  final VoidCallback onBrowseProjects;

  @override
  Widget build(BuildContext context) {
    switch (app.status) {
      case HomeApplicationStatus.accepted:
        return WorkspaceSurface(
          padding: EdgeInsets.all(16.w),
          borderColor: HomeDesignTokens.greenBorder,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Next Step',
                style: WorkspaceTokens.cardTitleStyle(
                  context: context,
                  fontSize: 14.5.sp,
                ),
              ),
              SizedBox(height: 4.h),
              Text(
                'Your membership will be verified before opening the workspace.',
                style: WorkspaceTokens.captionStyle(
                  context: context,
                  fontSize: 12.sp,
                ),
              ),
              if (workspaceMessage != null) ...[
                SizedBox(height: 10.h),
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(10.w),
                  decoration: BoxDecoration(
                    color: HomeDesignTokens.amberBg,
                    borderRadius: BorderRadius.circular(10.r),
                    border: Border.all(color: HomeDesignTokens.amberBorder),
                  ),
                  child: Text(
                    workspaceMessage!,
                    style: WorkspaceTokens.captionStyle(
                      context: context,
                      color: HomeDesignTokens.amberText,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
              SizedBox(height: 14.h),
              WorkspacePrimaryButton(
                label: 'Open Project Workspace',
                icon: Icons.layers_rounded,
                isLoading: isCheckingWorkspace,
                onPressed: onOpenWorkspace,
              ),
            ],
          ),
        );

      case HomeApplicationStatus.pending:
        return WorkspaceSurface(
          padding: EdgeInsets.all(16.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'What Happens Next?',
                style: WorkspaceTokens.cardTitleStyle(
                  context: context,
                  fontSize: 14.5.sp,
                ),
              ),
              SizedBox(height: 4.h),
              Text(
                'This screen updates automatically as soon as the project leader accepts or rejects your application.',
                style: WorkspaceTokens.captionStyle(
                  context: context,
                  fontSize: 12.sp,
                ),
              ),
              SizedBox(height: 12.h),
              WorkspaceSecondaryButton(
                label: 'Browse Other Projects',
                icon: Icons.explore_outlined,
                tinted: true,
                onPressed: onBrowseProjects,
              ),
            ],
          ),
        );

      case HomeApplicationStatus.rejected:
        return WorkspaceSurface(
          padding: EdgeInsets.all(16.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Keep Moving Forward',
                style: WorkspaceTokens.cardTitleStyle(
                  context: context,
                  fontSize: 14.5.sp,
                ),
              ),
              SizedBox(height: 4.h),
              Text(
                'Other teams are actively looking for collaborators with your skills.',
                style: WorkspaceTokens.captionStyle(
                  context: context,
                  fontSize: 12.sp,
                ),
              ),
              SizedBox(height: 12.h),
              WorkspacePrimaryButton(
                label: 'Browse Open Projects',
                icon: Icons.explore_rounded,
                onPressed: onBrowseProjects,
              ),
            ],
          ),
        );

      case HomeApplicationStatus.other:
        return WorkspaceSurface(
          padding: EdgeInsets.all(16.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Application Status: ${app.statusLabel}',
                style: WorkspaceTokens.cardTitleStyle(
                  context: context,
                  fontSize: 14.5.sp,
                ),
              ),
              SizedBox(height: 4.h),
              Text(
                app.statusExplanation,
                style: WorkspaceTokens.captionStyle(
                  context: context,
                  fontSize: 12.sp,
                ),
              ),
            ],
          ),
        );
    }
  }
}
