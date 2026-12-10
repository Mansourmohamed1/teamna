import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:t2mna/core/constants/app_design.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/presentation/cubit/workspace_management_cubit.dart';
import 'package:t2mna/features/task_management/data/models/project_task_model.dart';
import 'package:t2mna/features/task_management/presentation/cubit/task_cubit.dart';

class WorkspaceOverview extends StatelessWidget {
  const WorkspaceOverview({
    super.key,
    required this.project,
    required this.taskCubit,
    required this.isLeader,
    this.canManageApplications = false,
    required this.onOpenTab,
    required this.onOpenSettings,
  });
  final ProjectWorkspaceModel project;
  final TaskCubit taskCubit;
  final bool isLeader;
  final bool canManageApplications;
  final ValueChanged<int> onOpenTab;
  final VoidCallback onOpenSettings;

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<WorkspaceManagementCubit, WorkspaceManagementState>(
    builder: (context, workspace) => BlocBuilder<TaskCubit, TaskState>(
      bloc: taskCubit,
      builder: (context, tasksState) {
        final tasks = tasksState.tasks;
        final done = tasks
            .where((t) => t.status == ProjectTaskStatus.done)
            .length;
        final progress = tasks
            .where((t) => t.status == ProjectTaskStatus.inProgress)
            .length;
        final blocked = tasks
            .where((t) => t.status == ProjectTaskStatus.blocked)
            .length;
        final overdue = tasks
            .where(
              (t) =>
                  t.dueDate != null &&
                  t.dueDate!.isBefore(DateTime.now()) &&
                  t.status != ProjectTaskStatus.done,
            )
            .length;
        final ratio = tasks.isEmpty ? 0.0 : done / tasks.length;
        final recent = [...tasks]
          ..sort(
            (a, b) => (b.updatedAt ?? b.createdAt ?? DateTime(0)).compareTo(
              a.updatedAt ?? a.createdAt ?? DateTime(0),
            ),
          );
        final metrics = <_Metric>[
          _Metric(
            'Total tasks',
            tasks.length,
            Icons.checklist_rounded,
            AppColors.primaryColor,
          ),
          _Metric(
            'In progress',
            progress,
            Icons.play_circle_outline_rounded,
            AppColors.orangeColor,
          ),
          _Metric('Blocked', blocked, Icons.block_rounded, AppColors.redColor),
          _Metric(
            'Overdue',
            overdue,
            Icons.event_busy_rounded,
            AppColors.redColor,
          ),
          _Metric(
            'Team members',
            workspace.members.length,
            Icons.group_outlined,
            AppColors.greenColor,
          ),
          if (canManageApplications)
            _Metric(
              'Applications',
              workspace.applications.where((a) => a.status == 'pending').length,
              Icons.person_add_alt_rounded,
              AppColors.purple500,
            ),
        ];
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            AppDesign.padding,
            14,
            AppDesign.padding,
            32,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _ProjectHero(project: project, onSettings: onOpenSettings),
              const SizedBox(height: 16),
              Text(
                'Project health',
                style: TextStyles.body.copyWith(color: AppColors.primaryColor),
              ),
              const SizedBox(height: 9),
              _ProgressCard(
                ratio: ratio,
                done: done,
                total: tasks.length,
                overdue: overdue,
              ),
              const SizedBox(height: 12),
              _MetricGrid(metrics: metrics),
              const SizedBox(height: 18),
              Text(
                'Quick actions',
                style: TextStyles.body.copyWith(color: AppColors.primaryColor),
              ),
              const SizedBox(height: 9),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _QuickAction(
                    Icons.checklist_rounded,
                    isLeader ? 'Manage tasks' : 'My tasks',
                    () => onOpenTab(isLeader ? 3 : 2),
                  ),
                  _QuickAction(
                    Icons.groups_2_outlined,
                    'Team',
                    () => onOpenTab(1),
                  ),
                  _QuickAction(
                    Icons.sync_alt_rounded,
                    'Handoffs',
                    () => onOpenTab(isLeader ? 4 : 3),
                  ),
                  if (canManageApplications)
                    _QuickAction(
                      Icons.person_search_outlined,
                      'Applications',
                      () => onOpenTab(1),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Text(
                    'Recent task updates',
                    style: TextStyles.body.copyWith(
                      color: AppColors.primaryColor,
                    ),
                  ),
                  const Spacer(),
                  if (tasks.isNotEmpty)
                    TextButton(
                      onPressed: () => onOpenTab(isLeader ? 3 : 2),
                      child: const Text('View tasks'),
                    ),
                ],
              ),
              if (tasksState.loading ||
                  workspace.loading && workspace.members.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(28),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (tasksState.error != null || workspace.error != null)
                _MessageCard(
                  tasksState.error ?? workspace.error!,
                  Icons.cloud_off_rounded,
                )
              else if (recent.isEmpty)
                const _MessageCard(
                  'No task activity yet. Create a task to start tracking project progress.',
                  Icons.timeline_outlined,
                )
              else
                ...recent.take(5).map(_ActivityCard.new),
            ],
          ),
        );
      },
    ),
  );
}

class _ProjectHero extends StatelessWidget {
  const _ProjectHero({required this.project, required this.onSettings});
  final ProjectWorkspaceModel project;
  final VoidCallback onSettings;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: AppColors.primaryColor,
      borderRadius: BorderRadius.circular(22),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                project.projectName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyles.title1.copyWith(color: Colors.white),
              ),
            ),
            IconButton(
              onPressed: onSettings,
              icon: const Icon(Icons.settings_outlined, color: Colors.white),
              tooltip: 'Project settings',
            ),
          ],
        ),
        if (project.domainId.isNotEmpty || project.status.isNotEmpty)
          Wrap(
            spacing: 7,
            children: [
              if (project.status.isNotEmpty) _HeroPill(project.status),
              if (project.domainId.isNotEmpty) _HeroPill(project.domainId),
            ],
          ),
        if (project.problemStatement.trim().isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(
            project.problemStatement,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyles.caption2.copyWith(
              color: Colors.white.withValues(alpha: .86),
              height: 1.45,
            ),
          ),
        ],
      ],
    ),
  );
}

class _HeroPill extends StatelessWidget {
  const _HeroPill(this.label);
  final String label;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .15),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      label,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 11,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({
    required this.ratio,
    required this.done,
    required this.total,
    required this.overdue,
  });
  final double ratio;
  final int done, total, overdue;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(15),
    decoration: _card,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              '${(ratio * 100).round()}% complete',
              style: TextStyles.caption.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.primaryColor,
              ),
            ),
            const Spacer(),
            Text(
              '$done of $total tasks',
              style: TextStyles.caption2.copyWith(color: AppColors.greyColor),
            ),
          ],
        ),
        const SizedBox(height: 11),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 7,
            backgroundColor: AppColors.lightPurpleColor,
            valueColor: const AlwaysStoppedAnimation(AppColors.greenColor),
          ),
        ),
        if (overdue > 0)
          Padding(
            padding: const EdgeInsets.only(top: 9),
            child: Text(
              '$overdue overdue ${overdue == 1 ? 'task needs' : 'tasks need'} attention',
              style: TextStyles.caption2.copyWith(
                color: AppColors.redColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    ),
  );
}

class _Metric {
  const _Metric(this.label, this.value, this.icon, this.color);
  final String label;
  final int value;
  final IconData icon;
  final Color color;
}

class _MetricGrid extends StatelessWidget {
  const _MetricGrid({required this.metrics});
  final List<_Metric> metrics;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, c) => GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: metrics.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: c.maxWidth < 460 ? 2 : 3,
        childAspectRatio: 2.05,
        crossAxisSpacing: 9,
        mainAxisSpacing: 9,
      ),
      itemBuilder: (_, i) {
        final m = metrics[i];
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: _card,
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: m.color.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(m.icon, size: 18, color: m.color),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${m.value}',
                      style: TextStyles.caption.copyWith(
                        color: AppColors.primaryColor,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      m.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyles.caption2.copyWith(
                        color: AppColors.greyColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}

class _QuickAction extends StatelessWidget {
  const _QuickAction(this.icon, this.label, this.onTap);
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: onTap,
    icon: Icon(icon, size: 17),
    label: Text(label),
    style: OutlinedButton.styleFrom(
      foregroundColor: AppColors.primaryColor,
      side: BorderSide(color: AppColors.primaryColor.withValues(alpha: .16)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard(this.task);
  final ProjectTaskModel task;
  @override
  Widget build(BuildContext context) {
    final date = task.updatedAt ?? task.createdAt;
    final label = date == null
        ? 'Recently'
        : DateTime.now().difference(date).inDays > 0
        ? '${DateTime.now().difference(date).inDays}d ago'
        : 'Recently';
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: _card,
      child: Row(
        children: [
          const CircleAvatar(
            radius: 18,
            backgroundColor: AppColors.lightPurpleColor,
            child: Icon(
              Icons.task_alt_rounded,
              color: AppColors.primaryColor,
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyles.caption.copyWith(
                    color: AppColors.primaryColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  'Task updated · $label',
                  style: TextStyles.caption2.copyWith(
                    color: AppColors.greyColor,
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

class _MessageCard extends StatelessWidget {
  const _MessageCard(this.message, this.icon);
  final String message;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 8),
    padding: const EdgeInsets.all(18),
    decoration: _card,
    child: Row(
      children: [
        Icon(icon, color: AppColors.lightPrimaryColor),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            message,
            style: TextStyles.caption2.copyWith(
              color: AppColors.greyColor,
              height: 1.4,
            ),
          ),
        ),
      ],
    ),
  );
}

final _card = BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.circular(16),
  border: Border.all(color: AppColors.primaryColor.withValues(alpha: .07)),
);
