import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_design.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/routes/app_routes.dart';
import 'package:t2mna/core/routes/routes_name.dart';
import 'package:t2mna/core/shared/widgets/custom_button.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_task_model.dart';
import 'package:t2mna/features/project_workspace/presentation/cubit/workspace_overview_cubit.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/overview/attention_required_card.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/overview/project_progress_card.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/overview/recent_activity_section.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/overview/task_statistics_grid.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/overview/workspace_overview_skeleton.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/overview/workspace_overview_theme.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/overview/workspace_project_hero.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/overview/workspace_task_detail_sheet.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/overview/workspace_team_summary.dart';

class WorkspaceOverview extends StatelessWidget {
  final ProjectWorkspaceModel project;
  final VoidCallback? onOpenTeam;
  final VoidCallback? onOpenApplications;
  final ValueChanged<int?>? onOpenBoard;
  final VoidCallback? onOpenMeetings;

  const WorkspaceOverview({
    super.key,
    required this.project,
    this.onOpenTeam,
    this.onOpenApplications,
    this.onOpenBoard,
    this.onOpenMeetings,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<WorkspaceOverviewCubit, WorkspaceOverviewState>(
      builder: (context, state) {
        if (state is WorkspaceOverviewInitial ||
            state is WorkspaceOverviewLoading) {
          return const WorkspaceOverviewSkeleton();
        }

        if (state is WorkspaceOverviewMissing) {
          return _OverviewStatusView(
            icon: Icons.folder_off_outlined,
            iconColor: AppColors.primaryColor,
            title: 'Project Unavailable',
            message: state.message,
            actionLabel: 'Retry',
            onAction: () => context.read<WorkspaceOverviewCubit>().refresh(),
          );
        }

        if (state is WorkspaceOverviewError) {
          return _OverviewStatusView(
            icon: Icons.cloud_off_rounded,
            iconColor: AppColors.redColor,
            title: 'Could Not Load Overview',
            message: state.message,
            actionLabel: 'Try Again',
            onAction: () => context.read<WorkspaceOverviewCubit>().refresh(),
          );
        }

        final loaded = state as WorkspaceOverviewLoaded;
        final summary = loaded.summary;
        final memberNames = {
          for (final member in summary.members)
            member.userId: member.displayName,
        };

        void openBoardFilter([int? filterIndex]) {
          onOpenBoard?.call(filterIndex);
        }

        Future<void> showTaskDetail(WorkspaceTaskModel task) async {
          final boardFilter = await WorkspaceTaskDetailSheet.show(
            context,
            task: task,
            assigneeDisplayName: memberNames[task.assigneeId],
          );
          if (context.mounted && boardFilter != null) {
            openBoardFilter(boardFilter);
          }
        }

        Future<void> showTaskList({
          required String title,
          required String subtitle,
          required List<WorkspaceTaskModel> tasks,
          required Color accentColor,
        }) async {
          final action = await WorkspaceTaskListSheet.show(
            context,
            title: title,
            subtitle: subtitle,
            tasks: tasks,
            accentColor: accentColor,
            memberNames: memberNames,
          );
          if (!context.mounted || action == null) return;
          if (action.task != null) {
            await showTaskDetail(action.task!);
          } else if (action.boardFilterIndex != null) {
            openBoardFilter(action.boardFilterIndex);
          }
        }

        return RefreshIndicator(
          color: AppColors.primaryColor,
          backgroundColor: Theme.of(context).colorScheme.surface,
          onRefresh: () => context.read<WorkspaceOverviewCubit>().refresh(),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              AppDesign.padding,
              12.h,
              AppDesign.padding,
              28.h,
            ),
            children: [
              WorkspaceProjectHero(
                project: summary.project,
                currentUserRoleLabel: summary.currentUserRoleLabel,
                isLeader: summary.isLeader,
              ).animate().fadeIn(duration: 200.ms).slideY(begin: 0.04, end: 0),
              if (loaded.tasksErrorMessage != null) ...[
                SizedBox(height: 12.h),
                _InlineSyncWarningBanner(
                  message: loaded.tasksErrorMessage!,
                  onRetry: () =>
                      context.read<WorkspaceOverviewCubit>().refresh(),
                ),
              ],
              SizedBox(height: 14.h),
              ProjectProgressCard(summary: summary)
                  .animate()
                  .fadeIn(delay: 35.ms, duration: 220.ms)
                  .slideY(begin: 0.04, end: 0),
              if (summary.hasAttentionItems ||
                  summary.totalActiveTasks > 0 ||
                  (!summary.isLeader && summary.nextDueTask != null)) ...[
                SizedBox(height: 14.h),
                AttentionRequiredCard(
                      summary: summary,
                      onOpenBoardFilter: (filterIndex) =>
                          openBoardFilter(filterIndex),
                      onOpenOverdue: () => showTaskList(
                        title: 'Overdue Tasks',
                        subtitle: summary.isLeader
                            ? 'Active project tasks past their due date'
                            : 'Your assigned tasks past their due date',
                        tasks: summary.overdueTasks,
                        accentColor: AppColors.redColor,
                      ),
                      onOpenDueSoon: () => showTaskList(
                        title: 'Due Soon',
                        subtitle: 'Scheduled within the next 3 days',
                        tasks: summary.dueSoonTasks,
                        accentColor: AppColors.orangeColor,
                      ),
                      onOpenTaskDetail: showTaskDetail,
                    )
                    .animate()
                    .fadeIn(delay: 65.ms, duration: 220.ms)
                    .slideY(begin: 0.04, end: 0),
              ],
              SizedBox(height: 18.h),
              TaskStatisticsGrid(
                    summary: summary,
                    onStatusTap: (status) =>
                        openBoardFilter(status.boardFilterIndex),
                    onOpenBoard: () => openBoardFilter(),
                  )
                  .animate()
                  .fadeIn(delay: 95.ms, duration: 220.ms)
                  .slideY(begin: 0.04, end: 0),
              SizedBox(height: 18.h),
              WorkspaceTeamSummary(
                    summary: summary,
                    onOpenTeam: onOpenTeam ?? () {},
                    onOpenApplications: summary.isLeader
                        ? onOpenApplications
                        : null,
                  )
                  .animate()
                  .fadeIn(delay: 125.ms, duration: 220.ms)
                  .slideY(begin: 0.04, end: 0),
              SizedBox(height: 18.h),
              _WorkspaceMeetingRoomCard(
                    onTap:
                        onOpenMeetings ??
                        () {
                          final actorId =
                              FirebaseAuth.instance.currentUser?.uid ?? '';
                          Navigator.of(context).pushNamed(
                            RouteNames.meetingRoom,
                            arguments: MeetingRoomRouteArguments(
                              projectId: summary.project.id,
                              actorId: actorId,
                              isPrimaryLeader:
                                  summary.project.createdByUserId == actorId,
                              canCreateMeetings:
                                  summary
                                      .project
                                      .members[actorId]
                                      ?.permissions['createMeetings'] ==
                                  true,
                              canManageMeetings:
                                  summary
                                      .project
                                      .members[actorId]
                                      ?.permissions['manageMeetings'] ==
                                  true,
                            ),
                          );
                        },
                  )
                  .animate()
                  .fadeIn(delay: 140.ms, duration: 220.ms)
                  .slideY(begin: 0.04, end: 0),
              SizedBox(height: 18.h),
              RecentActivitySection(summary: summary, onTaskTap: showTaskDetail)
                  .animate()
                  .fadeIn(delay: 155.ms, duration: 220.ms)
                  .slideY(begin: 0.04, end: 0),
            ],
          ),
        );
      },
    );
  }
}

class _InlineSyncWarningBanner extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _InlineSyncWarningBanner({
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: AppColors.lighRedColor.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: AppColors.redColor.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(
            Icons.sync_problem_rounded,
            color: AppColors.redColor,
            size: 18.sp,
          ),
          SizedBox(width: 8.w),
          Expanded(
            child: Text(
              message,
              style: TextStyles.caption2.copyWith(
                fontFamily: AppFonts.Poppins,
                color: Theme.of(context).colorScheme.onSurface,
                fontSize: 11.5.sp,
              ),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            style: TextButton.styleFrom(
              padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              'Retry',
              style: TextStyles.caption2.copyWith(
                fontFamily: AppFonts.Poppins,
                color: AppColors.redColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OverviewStatusView extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  const _OverviewStatusView({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: AppColors.primaryColor,
      onRefresh: () async => onAction(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.all(AppDesign.padding),
        children: [
          SizedBox(height: 64.h),
          Container(
            padding: EdgeInsets.all(24.w),
            decoration: WorkspaceOverviewStyle.cardDecoration(context: context),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56.w,
                  height: 56.w,
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(16.r),
                  ),
                  child: Icon(icon, color: iconColor, size: 28.sp),
                ),
                SizedBox(height: 14.h),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyles.title2.copyWith(
                    fontFamily: AppFonts.Poppins,
                    color: Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.w700,
                    fontSize: 17.sp,
                  ),
                ),
                SizedBox(height: 6.h),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: TextStyles.caption2.copyWith(
                    fontFamily: AppFonts.Poppins,
                    color: AppColors.greyColor,
                    fontSize: 12.5.sp,
                    height: 1.45,
                  ),
                ),
                SizedBox(height: 18.h),
                AppButton(text: actionLabel, height: 44.h, onPressed: onAction),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WorkspaceMeetingRoomCard extends StatelessWidget {
  const _WorkspaceMeetingRoomCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    final colors = Theme.of(context).colorScheme;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20.r),
        child: Container(
          padding: EdgeInsets.all(15.w),
          decoration: WorkspaceOverviewStyle.cardDecoration(context: context),
          child: Row(
            children: [
              Container(
                width: 44.w,
                height: 44.w,
                decoration: BoxDecoration(
                  color: semantic.selectedSurface,
                  borderRadius: BorderRadius.circular(14.r),
                ),
                child: Icon(
                  Icons.video_call_rounded,
                  color: colors.primary,
                  size: 24.sp,
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ar ? 'غرفة الاجتماعات' : 'Meeting Room',
                      style: TextStyles.body.copyWith(
                        fontFamily: AppFonts.Poppins,
                        color: semantic.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 14.5.sp,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      ar
                          ? 'نظّم اجتماعات الفريق وانضم للمكالمات المباشرة وتابع الحالة.'
                          : 'Schedule team standups, join live calls, and track meeting status.',
                      style: TextStyles.caption2.copyWith(
                        fontFamily: AppFonts.Poppins,
                        color: semantic.textSecondary,
                        fontSize: 11.5.sp,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 16.sp,
                color: colors.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
