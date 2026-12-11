import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/features/home/domain/entities/home_summary_entity.dart';
import 'package:t2mna/features/home/presentation/widgets/home_workspace_card.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_states.dart';

class ContinueJourneySection extends StatelessWidget {
  const ContinueJourneySection({
    super.key,
    required this.activeProjects,
    required this.onOpenWorkspace,
    this.onViewAllWorkspaces,
    this.onExploreProjects,
    this.errorMessage,
    this.onRetry,
  });

  final List<HomeContinueProject> activeProjects;
  final ValueChanged<HomeContinueProject> onOpenWorkspace;
  final VoidCallback? onViewAllWorkspaces;
  final VoidCallback? onExploreProjects;
  final String? errorMessage;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final visible = activeProjects.take(2).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HomeSectionHeader(
          eyebrow: 'Active teams',
          title: 'Continue Your Journey',
          subtitle: activeProjects.isEmpty
              ? 'Your active team workspaces will appear here'
              : 'Pick up right where you left off',
          count: activeProjects.isNotEmpty ? activeProjects.length : null,
          actionLabel: activeProjects.isNotEmpty && onViewAllWorkspaces != null
              ? 'View All'
              : null,
          onActionTap: activeProjects.isNotEmpty ? onViewAllWorkspaces : null,
        ),
        SizedBox(height: 12.h),
        if (errorMessage != null)
          WorkspaceErrorState(
            title: 'Workspaces Unavailable',
            message: errorMessage!,
            onRetry: onRetry,
          )
        else if (visible.isEmpty)
          WorkspaceEmptyState(
            icon: Icons.workspaces_outline,
            title: 'No active workspaces yet',
            subtitle: 'Join a team from Explore or start your own project to collaborate with teammates.',
            actionLabel: onExploreProjects != null ? 'Explore Projects' : null,
            onAction: onExploreProjects,
          )
        else ...[
          for (var i = 0; i < visible.length; i++) ...[
            HomeWorkspaceCard(
              item: visible[i],
              isPrimarySpotlight: i == 0,
              onOpenWorkspace: () => onOpenWorkspace(visible[i]),
            ),
            if (i < visible.length - 1) SizedBox(height: 12.h),
          ],
          if (activeProjects.length > 2 && onViewAllWorkspaces != null) ...[
            SizedBox(height: 8.h),
            Center(
              child: TextButton.icon(
                onPressed: onViewAllWorkspaces,
                icon: Icon(
                  Icons.layers_outlined,
                  size: 16.sp,
                  color: AppColors.primaryColor,
                ),
                label: Text(
                  'View All Workspaces (${activeProjects.length})',
                  style: TextStyles.caption.copyWith(
                    fontFamily: AppFonts.Poppins,
                    color: AppColors.primaryColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5.sp,
                  ),
                ),
              ),
            ),
          ],
        ],
      ],
    );
  }
}
