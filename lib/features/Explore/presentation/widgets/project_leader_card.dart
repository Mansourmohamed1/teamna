import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/shared/project_image_resolver.dart';
import 'package:t2mna/core/shared/widgets/profile_photo_preview.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';

class ProjectLeaderCard extends StatelessWidget {
  final String leaderName;
  final String commitment;
  final bool verified;
  final String? photoUrl;
  final String roleLabel;
  final VoidCallback? onTap;

  const ProjectLeaderCard({
    super.key,
    required this.leaderName,
    required this.commitment,
    required this.verified,
    this.photoUrl,
    this.roleLabel = '',
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    final cleanName = leaderName.trim().isEmpty
        ? 'Project Leader'
        : leaderName.trim();
    final parts = cleanName
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .toList();
    final initials = parts.isEmpty
        ? 'PL'
        : parts.length == 1
        ? parts.first[0].toUpperCase()
        : '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    final validPhoto = ProjectImageResolver.sanitizeNetworkUrl(photoUrl);

    final subtitleParts = <String>[
      roleLabel.trim().isNotEmpty ? roleLabel.trim() : 'Project Leader',
      if (commitment.trim().isNotEmpty) commitment.trim(),
    ];

    return Material(
      color: semantic.card,
      borderRadius: BorderRadius.circular(18.r),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18.r),
        child: Container(
          padding: EdgeInsets.all(14.w),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18.r),
            border: Border.all(color: semantic.border),
            boxShadow: [
              BoxShadow(
                color: semantic.overlay.withValues(alpha: 0.045),
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            children: [
              ProfilePhotoPreview(
                photoUrl: validPhoto ?? '',
                child: Container(
                  width: 46.w,
                  height: 46.w,
                  decoration: BoxDecoration(
                    color: semantic.selectedSurface,
                    shape: BoxShape.circle,
                  ),
                  clipBehavior: Clip.antiAlias,
                  alignment: Alignment.center,
                  child: validPhoto != null
                      ? CachedNetworkImage(
                          imageUrl: validPhoto,
                          fit: BoxFit.cover,
                          width: 46.w,
                          height: 46.w,
                          errorWidget: (_, _, _) => Text(
                            initials,
                            style: TextStyles.caption.copyWith(
                              fontFamily: AppFonts.Poppins,
                              color: semantic.selected,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        )
                      : Text(
                          initials,
                          style: TextStyles.caption.copyWith(
                            fontFamily: AppFonts.Poppins,
                            color: semantic.selected,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            cleanName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyles.body.copyWith(
                              fontFamily: AppFonts.Poppins,
                              color: semantic.textPrimary,
                              fontWeight: FontWeight.w700,
                              fontSize: 14.5.sp,
                            ),
                          ),
                        ),
                        if (verified) ...[
                          SizedBox(width: 6.w),
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 7.w,
                              vertical: 2.h,
                            ),
                            decoration: BoxDecoration(
                              color: semantic.success.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(
                                AppSizes.radiusRound,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.verified_rounded,
                                  size: 11.sp,
                                  color: semantic.success,
                                ),
                                SizedBox(width: 3.w),
                                Text(
                                  'Verified',
                                  style: TextStyles.caption2.copyWith(
                                    fontFamily: AppFonts.Poppins,
                                    color: semantic.success,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 9.5.sp,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      subtitleParts.join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyles.caption2.copyWith(
                        fontFamily: AppFonts.Poppins,
                        color: semantic.textSecondary,
                        fontSize: 11.5.sp,
                      ),
                    ),
                  ],
                ),
              ),
              if (onTap != null)
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20.sp,
                  color: semantic.textSecondary,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
