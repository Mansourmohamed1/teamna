import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/features/home/domain/entities/home_project_entity.dart';
import 'package:t2mna/features/home/presentation/widgets/draft_pill_chiphs.dart';
import 'package:t2mna/features/home/presentation/widgets/draft_section_card.dart';

class DraftRolesCard extends StatelessWidget {
  final HomeProjectEntity draft;

  const DraftRolesCard({super.key, required this.draft});

  @override
  Widget build(BuildContext context) {
    return DraftSectionCard(
      title: 'Team Roles & Seats',
      child: draft.roles.isEmpty
          ? Text(
              'No specific roles added yet (${draft.totalOpenSeats} open seats).',
              style: TextStyles.caption2.copyWith(
                fontFamily: AppFonts.Poppins,
                color: AppColors.blurcl,
              ),
            )
          : Column(
              children: draft.roles
                  .map(
                    (role) => Padding(
                      padding: EdgeInsets.only(bottom: 8.h),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            role.title,
                            style: TextStyles.caption.copyWith(
                              fontFamily: AppFonts.Poppins,
                              color: Theme.of(context).colorScheme.onSurface,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          DraftPillChip(
                            label:
                                '${role.count} ${role.count == 1 ? 'person' : 'people'}',
                            bgColor: AppColors.purple500.withValues(
                              alpha: 0.12,
                            ),
                            textColor: AppColors.primaryColor,
                          ),
                        ],
                      ),
                    ),
                  )
                  .toList(),
            ),
    );
  }
}
