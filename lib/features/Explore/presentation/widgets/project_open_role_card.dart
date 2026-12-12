import 'package:flutter/material.dart';
import 'package:t2mna/core/constants/app_design.dart';
import 'package:t2mna/core/shared/widgets/custom_button.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';

import '../../domain/entities/explore_project_entity.dart';
import 'project_details_tag.dart';

class ProjectOpenRoleCard extends StatelessWidget {
  final ExploreRoleEntity role;
  final VoidCallback onApplyTap;

  const ProjectOpenRoleCard({
    super.key,
    required this.role,
    required this.onApplyTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(AppDesign.padding),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: role.filled
                  ? AppColors.lightGreenColor
                  : const Color(0xFFFFE8D6),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              role.filled ? Icons.check : Icons.code,
              color: role.filled ? AppColors.greenColor : AppColors.orangeColor,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  role.title,
                  style: TextStyles.body.copyWith(
                    color: AppColors.blackColor,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${role.commitment}${role.filled ? ' · Active' : ' · Open'}',
                  style: TextStyles.caption.copyWith(color: AppColors.blurcl),
                ),
              ],
            ),
          ),
          if (role.filled)
            const ProjectDetailsTag(
              text: 'Filled',
              backgroundColor: AppColors.lightGreenColor,
              foregroundColor: AppColors.greenColor,
            )
          else
            SizedBox(
              height: 36,
              child: AppButton(
                text: 'Apply',
                width: 80,
                height: 35,
                textStyle: TextStyles.caption.copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
                backgroundColor: AppColors.orangeColor,
                foregroundColor: AppColors.whiteColor,
                onPressed: onApplyTap,
              ),
            ),
        ],
      ),
    );
  }
}
