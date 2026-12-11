import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/theme/app_colors.dart';

class ProjectCarouselIndicator extends StatelessWidget {
  const ProjectCarouselIndicator({
    super.key,
    required this.itemCount,
    required this.currentIndex,
    this.onDotTap,
  });

  final int itemCount;
  final int currentIndex;
  final ValueChanged<int>? onDotTap;

  @override
  Widget build(BuildContext context) {
    if (itemCount <= 1) return const SizedBox.shrink();

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(itemCount, (index) {
        final isActive = index == currentIndex;
        return GestureDetector(
          onTap: onDotTap != null ? () => onDotTap!(index) : null,
          behavior: HitTestBehavior.opaque,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            margin: EdgeInsets.symmetric(horizontal: 3.5.w),
            width: isActive ? 22.w : 7.w,
            height: 7.h,
            decoration: BoxDecoration(
              color: isActive
                  ? AppColors.primaryColor
                  : AppColors.primaryColor.withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(AppSizes.radiusRound),
            ),
          ),
        );
      }),
    );
  }
}
