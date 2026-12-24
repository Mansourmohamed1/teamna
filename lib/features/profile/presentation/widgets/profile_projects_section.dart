import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/core/di/service_locator.dart';
import 'package:t2mna/features/Explore/presentation/cubit/explore_cubit.dart';
import 'package:t2mna/features/Explore/presentation/pages/project_details_screen.dart';
import 'package:t2mna/features/profile/domain/entities/profile_project_entity.dart';
import 'package:t2mna/features/profile/presentation/cubit/profile_projects_cubit.dart';
import 'package:t2mna/features/profile/presentation/cubit/profile_projects_state.dart';

class ProfileProjectsSection extends StatelessWidget {
  const ProfileProjectsSection({super.key, this.userId});

  final String? userId;

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;

    return BlocBuilder<ProfileProjectsCubit, ProfileProjectsState>(
      builder: (context, state) {
        return Container(
          padding: EdgeInsets.all(14.w),
          decoration: BoxDecoration(
            color: semantic.card,
            borderRadius: BorderRadius.circular(18.r),
            border: Border.all(color: semantic.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    Localizations.localeOf(context).languageCode == 'ar'
                        ? 'المشاريع'
                        : 'Projects',
                    style: TextStyles.subtitle.copyWith(
                      fontFamily: AppFonts.Poppins,
                      color: semantic.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 15.sp,
                    ),
                  ),
                  if (state is ProfileProjectsLoaded &&
                      state.projects.length > 3)
                    TextButton(
                      onPressed: () =>
                          _showAllProjectsSheet(context, state.projects),
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.symmetric(horizontal: 8.w),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        Localizations.localeOf(context).languageCode == 'ar'
                            ? 'عرض الكل (${state.projects.length})'
                            : 'View All (${state.projects.length})',
                        style: TextStyles.caption.copyWith(
                          fontFamily: AppFonts.Poppins,
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
              SizedBox(height: 10.h),
              if (state is ProfileProjectsLoading ||
                  state is ProfileProjectsInitial)
                _buildLoadingState(semantic)
              else if (state is ProfileProjectsError)
                _buildErrorState(context, semantic, state.message)
              else if (state is ProfileProjectsLoaded && state.projects.isEmpty)
                _buildEmptyState(semantic)
              else if (state is ProfileProjectsLoaded)
                Column(
                  children: [
                    for (var i = 0; i < state.projects.take(3).length; i++) ...[
                      if (i > 0) SizedBox(height: 10.h),
                      _ProfileProjectCard(
                        project: state.projects[i],
                        onTap: () =>
                            _openProjectDetails(context, state.projects[i].id),
                      ),
                    ],
                  ],
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLoadingState(AppSemanticColors semantic) {
    return Skeletonizer(
      enabled: true,
      child: Column(
        children: List.generate(
          2,
          (index) => Padding(
            padding: EdgeInsets.only(bottom: index == 0 ? 10.h : 0),
            child: Container(
              height: 82.h,
              decoration: BoxDecoration(
                color: semantic.surface,
                borderRadius: BorderRadius.circular(AppSizes.radiusLg),
                border: Border.all(color: semantic.border),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState(
    BuildContext context,
    AppSemanticColors semantic,
    String message,
  ) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: semantic.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(color: semantic.border),
      ),
      child: Column(
        children: [
          Icon(
            Icons.error_outline_rounded,
            color: AppColors.redColor,
            size: 28.sp,
          ),
          SizedBox(height: 6.h),
          Text(
            'Could not load projects',
            style: TextStyles.body.copyWith(
              fontFamily: AppFonts.Poppins,
              color: semantic.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 8.h),
          TextButton.icon(
            onPressed: () => context.read<ProfileProjectsCubit>().loadProjects(
              userId: userId,
            ),
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(AppSemanticColors semantic) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(vertical: 20.h, horizontal: 16.w),
      decoration: BoxDecoration(
        color: semantic.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(color: semantic.border),
      ),
      child: Column(
        children: [
          Icon(
            Icons.folder_open_rounded,
            color: semantic.textSecondary,
            size: 32.sp,
          ),
          SizedBox(height: 8.h),
          Text(
            'No projects yet',
            style: TextStyles.body.copyWith(
              fontFamily: AppFonts.Poppins,
              color: semantic.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            'Projects you create or join will appear here.',
            textAlign: TextAlign.center,
            style: TextStyles.caption.copyWith(
              fontFamily: AppFonts.Poppins,
              color: semantic.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  void _openProjectDetails(BuildContext context, String projectId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BlocProvider<ExploreCubit>(
          create: (_) => sl<ExploreCubit>(),
          child: ProjectDetailsScreen(projectId: projectId),
        ),
      ),
    );
  }

  void _showAllProjectsSheet(
    BuildContext context,
    List<ProfileProjectEntity> projects,
  ) {
    final semantic = context.appColors;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: semantic.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (sheetContext) {
        return DraggableScrollableSheet(
          initialChildSize: 0.72,
          minChildSize: 0.45,
          maxChildSize: 0.92,
          expand: false,
          builder: (_, controller) => Column(
            children: [
              SizedBox(height: 10.h),
              Container(
                width: 40.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: semantic.divider,
                  borderRadius: BorderRadius.circular(2.r),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 8.h),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'All Projects (${projects.length})',
                      style: TextStyles.subtitle.copyWith(
                        fontFamily: AppFonts.Poppins,
                        color: semantic.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(sheetContext),
                      icon: Icon(
                        Icons.close_rounded,
                        color: semantic.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.separated(
                  controller: controller,
                  padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 24.h),
                  itemCount: projects.length,
                  separatorBuilder: (_, _) => SizedBox(height: 10.h),
                  itemBuilder: (_, index) {
                    final project = projects[index];
                    return _ProfileProjectCard(
                      project: project,
                      onTap: () {
                        Navigator.pop(sheetContext);
                        _openProjectDetails(context, project.id);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ProfileProjectCard extends StatelessWidget {
  const _ProfileProjectCard({required this.project, required this.onTap});

  final ProfileProjectEntity project;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    final roleLabel = project.userRole.isNotEmpty ? project.userRole : 'Member';

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSizes.radiusLg),
      child: Container(
        padding: EdgeInsets.all(12.w),
        decoration: BoxDecoration(
          color: semantic.surface,
          borderRadius: BorderRadius.circular(AppSizes.radiusLg),
          border: Border.all(color: semantic.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    project.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyles.body.copyWith(
                      fontFamily: AppFonts.Poppins,
                      color: semantic.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                SizedBox(width: 8.w),
                _BadgeChip(
                  label: roleLabel,
                  color: project.isOwner
                      ? AppColors.primaryColor
                      : AppColors.greenColor,
                ),
              ],
            ),
            if (project.description.isNotEmpty) ...[
              SizedBox(height: 4.h),
              Text(
                project.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyles.caption.copyWith(
                  fontFamily: AppFonts.Poppins,
                  color: semantic.textSecondary,
                ),
              ),
            ],
            SizedBox(height: 8.h),
            Wrap(
              spacing: 10.w,
              runSpacing: 6.h,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (project.domain.isNotEmpty)
                  _MetaChip(
                    icon: Icons.category_outlined,
                    label: project.domain,
                    semantic: semantic,
                  ),
                _MetaChip(
                  icon: Icons.group_outlined,
                  label: '${project.activeMembers} members',
                  semantic: semantic,
                ),
                _MetaChip(
                  icon: Icons.circle,
                  iconSize: 8.sp,
                  iconColor: project.isCompleted
                      ? AppColors.greenColor
                      : (project.isArchived
                            ? semantic.textSecondary
                            : AppColors.primaryColor),
                  label: _formatStatus(project.status),
                  semantic: semantic,
                ),
                if (project.attachmentCount > 0)
                  _MetaChip(
                    icon: Icons.attach_file_rounded,
                    label:
                        '${project.attachmentCount} ${project.attachmentCount == 1 ? 'Resource' : 'Resources'}',
                    semantic: semantic,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatStatus(String raw) {
    final s = raw.trim().toLowerCase();
    if (s.isEmpty) return 'Active';
    return s[0].toUpperCase() + s.substring(1);
  }
}

class _BadgeChip extends StatelessWidget {
  const _BadgeChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Text(
        label,
        style: TextStyles.caption2.copyWith(
          fontFamily: AppFonts.Poppins,
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({
    required this.icon,
    required this.label,
    required this.semantic,
    this.iconSize,
    this.iconColor,
  });

  final IconData icon;
  final String label;
  final AppSemanticColors semantic;
  final double? iconSize;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: iconSize ?? 13.sp,
          color: iconColor ?? semantic.textSecondary,
        ),
        SizedBox(width: 4.w),
        Text(
          label,
          style: TextStyles.caption2.copyWith(
            fontFamily: AppFonts.Poppins,
            color: semantic.textSecondary,
          ),
        ),
      ],
    );
  }
}
