import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_design.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/routes/routes_name.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/domain/project_lifecycle.dart';
import 'package:t2mna/features/project_workspace/domain/workspace_permission_policy.dart';
import 'package:t2mna/features/project_workspace/data/repo/project_workspace_repo_imp.dart';
import 'package:t2mna/features/project_workspace/domain/usecase/project_workspace_usecase.dart';
import 'package:t2mna/features/project_workspace/presentation/cubit/project_workspace_cubit_cubit.dart';
import 'package:t2mna/features/project_workspace/presentation/pages/workspace_card.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_ui.dart';

enum _WorkspaceListFilter { all, leading, member }

class ProjectWorkspaceScreen extends StatefulWidget {
  const ProjectWorkspaceScreen({super.key, this.cubit, this.currentUserId});

  final ProjectWorkspaceCubitCubit? cubit;
  final String? currentUserId;

  @override
  State<ProjectWorkspaceScreen> createState() => ProjectWorkspaceScreenState();
}

class ProjectWorkspaceScreenState extends State<ProjectWorkspaceScreen> {
  late final ProjectWorkspaceCubitCubit _cubit;
  late final bool _ownsCubit;
  final _searchController = TextEditingController();
  String? _userId;
  String _query = '';
  _WorkspaceListFilter _filter = _WorkspaceListFilter.all;
  WorkspaceProjectTab _tab = WorkspaceProjectTab.active;

  @override
  void initState() {
    super.initState();
    _userId = widget.currentUserId ?? FirebaseAuth.instance.currentUser?.uid;
    _ownsCubit = widget.cubit == null;
    _cubit =
        widget.cubit ??
        ProjectWorkspaceCubitCubit(
          ProjectWorkspaceUsecase(ProjectWorkspaceRepoImp()),
        );

    if (_ownsCubit && _userId != null && _userId!.isNotEmpty) {
      refresh();
    }
  }

  void refresh() {
    final userId = _userId;
    if (userId == null || userId.isEmpty) return;
    _cubit.watchMyProjects(userId);
  }

  Future<void> _onRefresh() async {
    refresh();
    await _cubit.refreshEnrichments();
  }

  bool _isLeaderFor(ProjectWorkspaceModel project) {
    final uid = _userId ?? '';
    final member = WorkspacePermissionPolicy.resolveMember(
      project,
      const [],
      uid,
    );
    return WorkspacePermissionPolicy.canAccessLeadershipWorkspace(
      project,
      member,
      uid,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    if (_ownsCubit) {
      _cubit.close();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _cubit,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: TeamnaHomeBackground(
          child: SafeArea(
            bottom: false,
            child: _userId == null || _userId!.isEmpty
                ? Padding(
                    padding: EdgeInsets.all(AppDesign.padding),
                    child: Center(
                      child: WorkspaceEmptyState(
                        icon: Icons.lock_outline_rounded,
                        title:
                            Localizations.localeOf(context).languageCode == 'ar'
                            ? 'سجّل الدخول لفتح مساحة العمل'
                            : 'Sign in to open your workspace',
                        subtitle:
                            Localizations.localeOf(context).languageCode == 'ar'
                            ? 'سجّل الدخول لعرض المشاريع التي تقودها أو تشارك فيها.'
                            : 'Log in to view the projects you lead or collaborate on.',
                      ),
                    ),
                  )
                : BlocBuilder<
                    ProjectWorkspaceCubitCubit,
                    ProjectWorkspaceCubitState
                  >(
                    builder: (context, state) {
                      final allProjects = state is ProjectWorkspaceCubitSuccess
                          ? state.projects
                          : const <ProjectWorkspaceModel>[];
                      final tabProjects = allProjects
                          .where((p) => workspaceProjectTab(p.status) == _tab)
                          .toList();
                      final isArabic =
                          Localizations.localeOf(context).languageCode == 'ar';

                      return Column(
                        children: [
                          _WorkspaceHubHeader(
                            projectCount: allProjects.length,
                            isLoaded: state is ProjectWorkspaceCubitSuccess,
                            onRefresh: _onRefresh,
                          ),
                          if (state is ProjectWorkspaceCubitSuccess) ...[
                            Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: AppDesign.padding,
                              ),
                              child: _LifecycleTabs(
                                selected: _tab,
                                onChanged: (tab) => setState(() {
                                  _tab = tab;
                                  _filter = _WorkspaceListFilter.all;
                                  _query = '';
                                  _searchController.clear();
                                }),
                              ),
                            ),
                            SizedBox(height: 12.h),
                          ],
                          if (state is ProjectWorkspaceCubitSuccess &&
                              tabProjects.isNotEmpty) ...[
                            Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: AppDesign.padding,
                              ),
                              child: WorkspaceSearchField(
                                controller: _searchController,
                                query: _query,
                                hintText: isArabic
                                    ? 'ابحث عن المشاريع أو المجال أو التقنيات...'
                                    : 'Search projects, domain, or stack...',
                                onChanged: (value) =>
                                    setState(() => _query = value),
                              ),
                            ),
                            SizedBox(height: 10.h),
                            WorkspaceFilterPillBar<_WorkspaceListFilter>(
                              padding: EdgeInsets.symmetric(
                                horizontal: AppDesign.padding,
                              ),
                              selectedValue: _filter,
                              onSelected: (value) =>
                                  setState(() => _filter = value),
                              items: [
                                WorkspaceFilterItem(
                                  value: _WorkspaceListFilter.all,
                                  label: isArabic ? 'الكل' : 'All',
                                  count: tabProjects.length,
                                ),
                                WorkspaceFilterItem(
                                  value: _WorkspaceListFilter.leading,
                                  label: isArabic ? 'قيادة' : 'Leading',
                                  count: tabProjects.where(_isLeaderFor).length,
                                ),
                                WorkspaceFilterItem(
                                  value: _WorkspaceListFilter.member,
                                  label: isArabic ? 'عضو' : 'Member',
                                  count: tabProjects
                                      .where((p) => !_isLeaderFor(p))
                                      .length,
                                ),
                              ],
                            ),
                            SizedBox(height: 10.h),
                          ],
                          Expanded(child: _buildBody(context, state)),
                        ],
                      );
                    },
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, ProjectWorkspaceCubitState state) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    if (state is ProjectWorkspaceCubitLoading ||
        state is ProjectWorkspaceCubitInitial) {
      return WorkspaceLoadingSkeleton(
        padding: EdgeInsets.fromLTRB(
          AppDesign.padding,
          8.h,
          AppDesign.padding,
          96.h,
        ),
      );
    }

    if (state is ProjectWorkspaceCubitError) {
      return RefreshIndicator(
        color: AppColors.primaryColor,
        onRefresh: _onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.all(AppDesign.padding),
          children: [
            SizedBox(height: 40.h),
            WorkspaceErrorState(
              title: 'Could Not Load Projects',
              message: state.message,
              onRetry: refresh,
            ),
          ],
        ),
      );
    }

    if (state is ProjectWorkspaceCubitSuccess) {
      final tabProjects = state.projects
          .where((p) => workspaceProjectTab(p.status) == _tab)
          .toList();
      if (tabProjects.isEmpty) {
        return RefreshIndicator(
          color: AppColors.primaryColor,
          onRefresh: _onRefresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.all(AppDesign.padding),
            children: [
              SizedBox(height: 36.h),
              WorkspaceEmptyState(
                icon: switch (_tab) {
                  WorkspaceProjectTab.active => Icons.workspaces_outline,
                  WorkspaceProjectTab.completed => Icons.history_rounded,
                  WorkspaceProjectTab.archived => Icons.archive_outlined,
                },
                title: switch (_tab) {
                  WorkspaceProjectTab.active =>
                    isArabic ? 'لا توجد مشاريع نشطة' : 'No active projects',
                  WorkspaceProjectTab.completed =>
                    isArabic
                        ? 'لا توجد مشاريع مكتملة'
                        : 'No completed projects',
                  WorkspaceProjectTab.archived =>
                    isArabic ? 'لا توجد مشاريع مؤرشفة' : 'No archived projects',
                },
                subtitle: switch (_tab) {
                  WorkspaceProjectTab.active =>
                    isArabic
                        ? 'ستظهر هنا المشاريع التي تنشئها أو تنضم إليها أثناء تنفيذها.'
                        : 'Projects you create or join will appear here while they are in progress.',
                  WorkspaceProjectTab.completed =>
                    isArabic ? 'ستبقى المشاريع المكتملة هنا للرجوع إليها.' : 'Completed projects will remain available here for your records.',
                  WorkspaceProjectTab.archived =>
                    isArabic ? 'تبقى المشاريع المؤرشفة هنا ضمن سجل المشروع.' : 'Archived projects remain available here for project history.',
                },
              ),
            ],
          ),
        );
      }

      final q = _query.trim().toLowerCase();
      final filtered = tabProjects.where((project) {
        if (_filter == _WorkspaceListFilter.leading && !_isLeaderFor(project)) {
          return false;
        }
        if (_filter == _WorkspaceListFilter.member && _isLeaderFor(project)) {
          return false;
        }
        if (q.isEmpty) return true;
        final haystack = [
          project.projectName,
          project.problemStatement,
          project.domainId,
          ...project.techStack,
        ].join(' ').toLowerCase();
        return haystack.contains(q);
      }).toList();

      if (filtered.isEmpty) {
        return ListView(
          padding: EdgeInsets.all(AppDesign.padding),
          children: [
            SizedBox(height: 30.h),
            WorkspaceEmptyState(
              icon: Icons.search_off_rounded,
              title: 'No Matching Projects',
              subtitle: 'Try another keyword or reset your workspace filters.',
              actionLabel: 'Clear Filters',
              onAction: () {
                _searchController.clear();
                setState(() {
                  _query = '';
                  _filter = _WorkspaceListFilter.all;
                });
              },
            ),
          ],
        );
      }

      return RefreshIndicator(
        color: AppColors.primaryColor,
        backgroundColor: Theme.of(context).colorScheme.surface,
        onRefresh: _onRefresh,
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            AppDesign.padding,
            6.h,
            AppDesign.padding,
            100.h,
          ),
          itemCount: filtered.length,
          separatorBuilder: (_, _) => SizedBox(height: 14.h),
          itemBuilder: (context, index) {
            final project = filtered[index];
            return WorkspaceCard(
                  currentUserId: _userId!,
                  project: project,
                  memberProfiles: state.memberProfiles,
                  taskStats: state.taskStats[project.id],
                  onTap: () async {
                    final isLeader = _isLeaderFor(project);
                    await Navigator.pushNamed(
                      context,
                      isLeader
                          ? RouteNames.leaderWorkspace
                          : RouteNames.developerWorkspace,
                      arguments: project,
                    );
                  },
                  onMorePressed: () {
                    Navigator.pushNamed(
                      context,
                      RouteNames.taskBoard,
                      arguments: project,
                    );
                  },
                )
                .animate()
                .fadeIn(
                  delay: Duration(milliseconds: (index * 35).clamp(0, 180)),
                  duration: 200.ms,
                )
                .slideY(begin: 0.03, end: 0);
          },
        ),
      );
    }

    return const SizedBox.shrink();
  }
}

class _WorkspaceHubHeader extends StatelessWidget {
  const _WorkspaceHubHeader({
    required this.projectCount,
    required this.isLoaded,
    required this.onRefresh,
  });

  final int projectCount;
  final bool isLoaded;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppDesign.padding,
        14.h,
        AppDesign.padding,
        14.h,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        isArabic ? 'مساحة عمل المشاريع' : 'Project Workspace',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyles.headline2.copyWith(
                          fontFamily: AppFonts.Poppins,
                          color: Theme.of(context).colorScheme.onSurface,
                          fontSize: 22.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (isLoaded) ...[
                      SizedBox(width: 8.w),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 9.w,
                          vertical: 3.h,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.lightPurpleColor,
                          borderRadius: BorderRadius.circular(
                            AppSizes.radiusRound,
                          ),
                        ),
                        child: Text(
                          '$projectCount',
                          style: TextStyles.caption2.copyWith(
                            fontFamily: AppFonts.Poppins,
                            color: AppColors.primaryColor,
                            fontWeight: FontWeight.w700,
                            fontSize: 11.5.sp,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                SizedBox(height: 2.h),
                Text(
                  isArabic
                      ? 'مشاريعك النشطة وسجل مشاريعك'
                      : 'Your active projects and project history',
                  style: WorkspaceTokens.captionStyle(
                    context: context,
                    fontSize: 12.sp,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 10.w),
          Tooltip(
            message: isArabic ? 'تحديث المشاريع' : 'Refresh projects',
            child: Material(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(13.r),
              child: InkWell(
                onTap: onRefresh,
                borderRadius: BorderRadius.circular(13.r),
                child: Container(
                  width: 42.w,
                  height: 42.w,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(13.r),
                    border: Border.all(
                      color: Theme.of(context).colorScheme.outline,
                    ),
                  ),
                  child: Icon(
                    Icons.refresh_rounded,
                    size: 20.sp,
                    color: AppColors.primaryColor,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LifecycleTabs extends StatelessWidget {
  const _LifecycleTabs({required this.selected, required this.onChanged});

  final WorkspaceProjectTab selected;
  final ValueChanged<WorkspaceProjectTab> onChanged;

  @override
  Widget build(BuildContext context) {
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    final colors = Theme.of(context).colorScheme;
    final items = [
      (WorkspaceProjectTab.active, arabic ? 'النشطة' : 'Active'),
      (WorkspaceProjectTab.completed, arabic ? 'المكتملة' : 'Completed'),
      (WorkspaceProjectTab.archived, arabic ? 'المؤرشفة' : 'Archived'),
    ];
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colors.surface.withValues(alpha: 0.90),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        children: [
          for (final item in items)
            Expanded(
              child: Semantics(
                selected: selected == item.$1,
                button: true,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => onChanged(item.$1),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOutCubic,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: selected == item.$1
                            ? colors.primary
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        item.$2,
                        style: TextStyle(
                          fontFamily: AppFonts.Poppins,
                          fontSize: 12.5,
                          fontWeight: selected == item.$1
                              ? FontWeight.w700
                              : FontWeight.w600,
                          color: selected == item.$1
                              ? colors.onPrimary
                              : colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
