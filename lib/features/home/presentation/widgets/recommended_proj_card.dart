import 'package:flutter/material.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/features/home/domain/entities/home_project_entity.dart';

class RecommendedProjectCard extends StatelessWidget {
  final HomeProjectEntity project;
  const RecommendedProjectCard({super.key, required this.project});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.bordercl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  project.projectName,
                  style: TextStyles.body.copyWith(
                    color: AppColors.blackColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.purple500.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  project.domainId.isEmpty ? 'General' : project.domainId,
                  style: TextStyles.caption2.copyWith(
                    color: AppColors.primaryColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (project.problemStatement.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              project.problemStatement,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyles.caption2.copyWith(
                color: AppColors.lightPrimaryColor,
                height: 1.4,
              ),
            ),
          ],
          if (project.techStack.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: project.techStack
                  .take(4)
                  .map(
                    (tech) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.backgroundColor,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        tech,
                        style: TextStyles.caption2.copyWith(
                          color: AppColors.blackColor,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                '${project.totalOpenSeats} open seats',
                style: TextStyles.caption2.copyWith(
                  color: AppColors.orangeColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '${project.hoursPerWeek} · ${project.duration}',
                style: TextStyles.caption2.copyWith(color: AppColors.blurcl),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
