import 'package:flutter/material.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';

import 'project_details_tag.dart';

class ProjectLeaderCard extends StatelessWidget {
  final String leaderName;
  final String commitment;
  final bool verified;

  const ProjectLeaderCard({
    super.key,
    required this.leaderName,
    required this.commitment,
    required this.verified,
  });

  @override
  Widget build(BuildContext context) {
    final initials = leaderName
        .split(' ')
        .where((e) => e.isNotEmpty)
        .map((e) => e[0])
        .take(2)
        .join()
        .toUpperCase();

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: const Color(0xFFEFE5FF),
            child: Text(
              initials.isEmpty ? 'TL' : initials,
              style: TextStyles.caption,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  leaderName,
                  style: TextStyles.body.copyWith(color: AppColors.blackColor),
                ),
                const SizedBox(height: 3),
                Text(
                  'Team leader · $commitment',
                  style: TextStyles.caption.copyWith(
                    color: AppColors.greyColor,
                  ),
                ),
              ],
            ),
          ),
          if (verified)
            const ProjectDetailsTag(
              text: '✓ Verified',
              backgroundColor: AppColors.lightGreenColor,
              foregroundColor: AppColors.greenColor,
            ),
        ],
      ),
    );
  }
}
