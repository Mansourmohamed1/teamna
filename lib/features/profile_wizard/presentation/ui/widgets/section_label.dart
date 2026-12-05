import 'package:flutter/material.dart';
import 'package:teamna/core/constants/app_fonts.dart';
import 'package:teamna/core/constants/app_sizes.dart';
import 'package:teamna/core/theme/app_colors.dart';
import 'package:teamna/core/theme/app_text_style.dart';

class SectionLabel extends StatelessWidget {
  final String text;
  const SectionLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.sm),
      child: Text(
        text,
        style: TextStyles.caption2.copyWith(
          fontFamily: AppFonts.Poppins,
          fontWeight: FontWeight.w500,
          color: AppColors.blackColor,
        ),
      ),
    );
  }
}
