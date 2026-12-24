import 'package:t2mna/core/shared/widgets/profile_photo_preview.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/home/domain/entities/home_summary_entity.dart';

class DeveloperAvatar extends StatelessWidget {
  const DeveloperAvatar({
    super.key,
    required this.initials,
    this.photoUrl,
    this.size = 44,
  });

  final String initials;
  final String? photoUrl;
  final double size;

  @override
  Widget build(BuildContext context) {
    final url = photoUrl?.trim() ?? '';
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ProfilePhotoPreview(
      photoUrl: url,
      child: Container(
        width: size.w,
        height: size.w,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isDark
              ? context.appColors.selectedSurface
              : AppColors.lightPurpleColor,
          border: Border.all(
            color: isDark
                ? context.appColors.border
                : AppColors.whiteColor.withValues(alpha: 0.85),
            width: 1.5,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        alignment: Alignment.center,
        child: url.isNotEmpty
            ? CachedNetworkImage(
                imageUrl: url,
                width: size.w,
                height: size.w,
                fit: BoxFit.cover,
                placeholder: (_, _) =>
                    _Initials(initials: initials, size: size),
                errorWidget: (_, _, _) =>
                    _Initials(initials: initials, size: size),
              )
            : _Initials(initials: initials, size: size),
      ),
    );
  }
}

class _Initials extends StatelessWidget {
  const _Initials({required this.initials, required this.size});

  final String initials;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Text(
      initials.isEmpty ? 'D' : initials,
      style: TextStyle(
        fontFamily: AppFonts.Poppins,
        fontSize: (size * 0.34).sp,
        fontWeight: FontWeight.w700,
        color: AppColors.primaryColor,
      ),
    );
  }
}

class DeveloperSkillChip extends StatelessWidget {
  const DeveloperSkillChip({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: isDark
            ? context.appColors.selectedSurface
            : AppColors.lightPurpleColor,
        borderRadius: BorderRadius.circular(8.r),
      ),
      child: Text(
        label,
        style: TextStyles.caption2.copyWith(
          fontFamily: AppFonts.Poppins,
          color: isDark ? context.appColors.selected : AppColors.primaryColor,
          fontWeight: FontWeight.w600,
          fontSize: 10.5.sp,
        ),
      ),
    );
  }
}

class DeveloperDiscoveryCard extends StatelessWidget {
  const DeveloperDiscoveryCard({
    super.key,
    required this.person,
    required this.onTap,
    this.maxSkills = 4,
  });

  final HomePersonRecommendation person;
  final VoidCallback onTap;
  final int maxSkills;

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20.r),
        child: Container(
          decoration: BoxDecoration(
            color: semantic.card,
            borderRadius: BorderRadius.circular(20.r),
            border: Border.all(color: semantic.border),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryColor.withValues(alpha: 0.06),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.primaryColor, AppColors.purple500],
                  ),
                ),
                child: Row(
                  children: [
                    DeveloperAvatar(
                      initials: person.initials,
                      photoUrl: person.photoUrl,
                      size: 46,
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            person.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyles.caption.copyWith(
                              fontFamily: AppFonts.Poppins,
                              color: AppColors.whiteColor,
                              fontWeight: FontWeight.w700,
                              fontSize: 14.sp,
                            ),
                          ),
                          if (person.primaryRole.isNotEmpty) ...[
                            SizedBox(height: 2.h),
                            Text(
                              person.primaryRole,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyles.caption2.copyWith(
                                fontFamily: AppFonts.Poppins,
                                color: AppColors.whiteColor.withValues(
                                  alpha: 0.88,
                                ),
                                fontSize: 11.5.sp,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (person.experienceLevel.isNotEmpty)
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 8.w,
                          vertical: 4.h,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.whiteColor.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                        child: Text(
                          person.experienceLevel,
                          style: TextStyle(
                            fontFamily: AppFonts.Poppins,
                            fontSize: 10.sp,
                            fontWeight: FontWeight.w600,
                            color: AppColors.whiteColor,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(14.w, 12.h, 14.w, 14.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      person.effectiveBio,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyles.caption2.copyWith(
                        fontFamily: AppFonts.Poppins,
                        color: context.appColors.textPrimary,
                        height: 1.4,
                        fontSize: 12.sp,
                      ),
                    ),
                    if (person.skills.isNotEmpty) ...[
                      SizedBox(height: 10.h),
                      Wrap(
                        spacing: 6.w,
                        runSpacing: 6.h,
                        children: person.skills
                            .take(maxSkills)
                            .map((s) => DeveloperSkillChip(label: s))
                            .toList(),
                      ),
                    ],
                    SizedBox(height: 12.h),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          'View profile',
                          style: TextStyles.caption2.copyWith(
                            fontFamily: AppFonts.Poppins,
                            color: AppColors.primaryColor,
                            fontWeight: FontWeight.w700,
                            fontSize: 12.sp,
                          ),
                        ),
                        SizedBox(width: 4.w),
                        Icon(
                          Icons.arrow_forward_rounded,
                          size: 15.sp,
                          color: AppColors.primaryColor,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
