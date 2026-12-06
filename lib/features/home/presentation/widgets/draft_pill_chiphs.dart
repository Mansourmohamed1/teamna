import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/theme/app_text_style.dart';

class DraftPillChip extends StatelessWidget {
  final String label;
  final Color bgColor;
  final Color textColor;

  const DraftPillChip({
    super.key,
    required this.label,
    required this.bgColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14.r),
      ),
      child: Text(
        label,
        style: TextStyles.caption2.copyWith(
          fontFamily: AppFonts.Poppins,
          color: textColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
