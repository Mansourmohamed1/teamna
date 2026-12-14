import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/theme/app_text_style.dart';

class LeaderAppBar extends StatelessWidget {
  final String title;
  final VoidCallback? onBackTap;
  final Widget? trailing;

  const LeaderAppBar({
    super.key,
    required this.title,
    this.onBackTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        InkWell(
          onTap: onBackTap ?? () => Navigator.pop(context),
          borderRadius: BorderRadius.circular(AppSizes.radiusRound),
          child: Container(
            width: 40.w,
            height: 40.w,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              shape: BoxShape.circle,
              border: Border.all(color: Theme.of(context).colorScheme.outline),
            ),
            child: Icon(
              Icons.arrow_back,
              size: AppSizes.iconMedium.sp,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
        Text(
          title,
          style: TextStyles.subtitle.copyWith(
            fontFamily: AppFonts.Poppins,
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.w700,
          ),
        ),
        trailing ?? SizedBox(width: 40.w),
      ],
    );
  }
}
