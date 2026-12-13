import 'package:flutter/material.dart';
import 'package:t2mna/core/constants/app_design.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/leader_workspace/presentation/widgets/overview/overview_card.dart';
import 'package:t2mna/features/leader_workspace/presentation/widgets/workspace_common_widgets.dart';

class WorkspaceOverview extends StatelessWidget {
  final ProjectWorkspaceModel project;

  const WorkspaceOverview({super.key, required this.project});

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.fromLTRB(AppDesign.padding, 12, AppDesign.padding, 22),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: AppColors.primaryColor,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Stack(
            children: [
              Positioned(
                right: -20,
                top: -50,
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    color: AppColors.purple500.withValues(alpha: .70),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Sprint 2 · Week 3 of 8',
                          style: TextStyles.caption2.copyWith(
                            color: AppColors.whiteColor,
                          ),
                        ),
                        const Spacer(),
                        const WorkspacePill(
                          'On track',
                          AppColors.orangeColor,
                          AppColors.whiteColor,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '38% complete',
                      style: TextStyles.title1.copyWith(
                        color: Colors.white,
                        fontSize: 21,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: const LinearProgressIndicator(
                        value: .38,
                        minHeight: 6,
                        backgroundColor: Color(0xFF8D75C5),
                        valueColor: AlwaysStoppedAnimation(
                          AppColors.orangeColor,
                        ),
                      ),
                    ),
                    const SizedBox(height: 9),
                    Text(
                      '12 of 31 tasks done · 4 members active',
                      style: TextStyles.caption2.copyWith(
                        color: AppColors.whiteColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        InkWell(
          borderRadius: BorderRadius.circular(15),
          child: Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: context.appColors.error.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: context.appColors.card,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.warning_amber_rounded,
                    color: context.appColors.error,
                    size: 25,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '1 task is blocked',
                        style: TextStyles.caption.copyWith(
                          color: context.appColors.textPrimary,
                          fontWeight: FontWeight.w500,
                          fontSize: 18,
                        ),
                      ),
                      Text(
                        'Rider map is waiting on the Auth API',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyles.caption.copyWith(
                          color: context.appColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: context.appColors.error),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        WorkspaceSectionHeading(
          'Due this week',
          action: 'See board',
          onAction: () {},
        ),
        const SizedBox(height: 9),
        OverviewCard(project: project),
        const SizedBox(height: 17),
      ],
    ),
  );
}
