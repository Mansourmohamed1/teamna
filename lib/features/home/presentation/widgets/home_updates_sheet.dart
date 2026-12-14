import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/features/home/domain/entities/home_summary_entity.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_states.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_tokens.dart';
import 'package:t2mna/features/settings/presentation/pages/notifications_screen.dart';

class HomeUpdatesSheet extends StatelessWidget {
  const HomeUpdatesSheet({
    super.key,
    required this.summary,
    required this.onActionTap,
  });

  final HomeSummaryEntity summary;
  final ValueChanged<HomeNextActionItem> onActionTap;

  @override
  Widget build(BuildContext context) {
    final items = summary.whatsNextItems;

    return ClipRRect(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      const Color(0xFFFDF5EE),
                      AppColors.backgroundColor,
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: -60.h,
            right: -50.w,
            child: HomeAmbientDecoration(
              size: 220.w,
              color: AppColors.purple500,
            ),
          ),
          SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 20.h),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40.w,
                      height: 4.h,
                      decoration: BoxDecoration(
                        color: AppColors.blurcl.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(
                          AppSizes.radiusRound,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 16.h),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Personal Updates',
                              style: TextStyles.title2.copyWith(
                                fontFamily: AppFonts.Poppins,
                                color: Theme.of(context).colorScheme.onSurface,
                                fontWeight: FontWeight.w700,
                                fontSize: 18.sp,
                              ),
                            ),
                            SizedBox(height: 2.h),
                            Text(
                              summary.contextualSubtitle,
                              style: WorkspaceTokens.captionStyle(
                                context: context,
                                fontSize: 12.sp,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Notification settings',
                        onPressed: () {
                          Navigator.pop(context);
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const NotificationsScreen(),
                            ),
                          );
                        },
                        icon: Icon(
                          Icons.tune_rounded,
                          color: AppColors.primaryColor,
                          size: 21.sp,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 14.h),
                  if (items.isEmpty)
                    const WorkspaceEmptyState(
                      icon: Icons.notifications_none_rounded,
                      title: 'All caught up',
                      subtitle: 'No urgent alerts, pending handoffs, or overdue deadlines right now.',
                    )
                  else
                    ConstrainedBox(
                      constraints: BoxConstraints(maxHeight: 360.h),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: items.length,
                        separatorBuilder: (_, _) => SizedBox(height: 8.h),
                        itemBuilder: (context, index) {
                          final item = items[index];
                          return HomeGlassSurface(
                            onTap: () {
                              Navigator.pop(context);
                              onActionTap(item);
                            },
                            elevated: false,
                            radius: 18.r,
                            padding: EdgeInsets.all(12.w),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: WorkspaceTokens.cardTitleStyle(
                                          context: context,
                                          fontSize: 13.5.sp,
                                        ),
                                      ),
                                      SizedBox(height: 2.h),
                                      Text(
                                        item.subtitle,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: WorkspaceTokens.captionStyle(
                                          context: context,
                                          fontSize: 11.5.sp,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                SizedBox(width: 8.w),
                                Text(
                                  item.badgeLabel,
                                  style: WorkspaceTokens.captionStyle(
                                    context: context,
                                    color: AppColors.primaryColor,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 11.sp,
                                  ),
                                ),
                                SizedBox(width: 4.w),
                                Icon(
                                  Icons.arrow_forward_ios_rounded,
                                  size: 11.sp,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
