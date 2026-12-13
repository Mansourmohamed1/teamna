import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/home/domain/entities/home_summary_entity.dart';

class ProfileActivityTimeline extends StatelessWidget {
  const ProfileActivityTimeline({super.key, required this.activities});
  final List<HomeActivityEvent> activities;

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: semantic.card,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: semantic.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Recent activity',
            style: TextStyles.caption.copyWith(
              fontFamily: AppFonts.Poppins,
              color: semantic.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 13.h),
          if (activities.isEmpty)
            Row(
              children: [
                Icon(
                  Icons.timelapse_rounded,
                  color: semantic.selected,
                  size: 23.sp,
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: Text(
                    'Your project and application updates will appear here.',
                    style: TextStyles.caption2.copyWith(
                      fontFamily: AppFonts.Poppins,
                      color: semantic.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ...activities.take(5).map((event) => _TimelineRow(event: event)),
        ],
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.event});
  final HomeActivityEvent event;
  IconData get _icon => switch (event.type) {
    HomeActivityType.applicationAccepted => Icons.celebration_outlined,
    HomeActivityType.applicationRejected => Icons.info_outline_rounded,
    HomeActivityType.applicationSubmitted => Icons.send_outlined,
    HomeActivityType.taskCompleted => Icons.check_circle_outline_rounded,
    HomeActivityType.taskBlocked => Icons.error_outline_rounded,
    _ => Icons.bolt_outlined,
  };
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: 13.h),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 32.w,
              height: 32.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: context.appColors.selectedSurface,
              ),
              child: Icon(
                _icon,
                size: 16.sp,
                color: context.appColors.selected,
              ),
            ),
            Container(width: 1, height: 15.h, color: context.appColors.border),
          ],
        ),
        SizedBox(width: 10.w),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(top: 2.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyles.caption2.copyWith(
                    fontFamily: AppFonts.Poppins,
                    color: context.appColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  '${event.projectName} · ${_relative(event.timestamp)}',
                  style: TextStyles.caption2.copyWith(
                    fontFamily: AppFonts.Poppins,
                    color: context.appColors.mutedText,
                    fontSize: 10.5.sp,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
  String _relative(DateTime value) {
    final d = DateTime.now().difference(value);
    if (d.inMinutes < 60) return '${d.inMinutes.clamp(1, 59)}m ago';
    if (d.inHours < 24) return '${d.inHours}h ago';
    return '${d.inDays}d ago';
  }
}
