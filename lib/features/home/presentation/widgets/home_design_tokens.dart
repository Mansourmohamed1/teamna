import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/features/home/domain/entities/home_summary_entity.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_tokens.dart';

abstract final class HomeDesignTokens {
  static const Color amberText = Color(0xFFB45309);
  static const Color amberBg = Color(0xFFFEF3C7);
  static const Color amberBorder = Color(0xFFFDE68A);

  static const Color greenText = Color(0xFF15803D);
  static const Color greenBg = Color(0xFFDCFCE7);
  static const Color greenBorder = Color(0xFFBBF7D0);

  static const Color redText = Color(0xFFB91C1C);
  static const Color redBg = Color(0xFFFEE2E2);
  static const Color redBorder = Color(0xFFFECACA);

  static const Color neutralText = Color(0xFF475569);
  static const Color neutralBg = Color(0xFFF1F5F9);
  static const Color neutralBorder = Color(0xFFE2E8F0);

  static ({Color fg, Color bg, Color border, IconData icon})
  applicationStatusColors(HomeApplicationStatus status) {
    switch (status) {
      case HomeApplicationStatus.pending:
        return (
          fg: amberText,
          bg: amberBg,
          border: amberBorder,
          icon: Icons.schedule_rounded,
        );
      case HomeApplicationStatus.accepted:
        return (
          fg: greenText,
          bg: greenBg,
          border: greenBorder,
          icon: Icons.check_circle_rounded,
        );
      case HomeApplicationStatus.rejected:
        return (
          fg: redText,
          bg: redBg,
          border: redBorder,
          icon: Icons.cancel_rounded,
        );
      case HomeApplicationStatus.other:
        return (
          fg: neutralText,
          bg: neutralBg,
          border: neutralBorder,
          icon: Icons.info_outline_rounded,
        );
    }
  }

  static String formatDateTime(DateTime dt) {
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '${WorkspaceTokens.formatShortDate(dt)} · $hour:$minute $period';
  }
}

class HomeApplicationStatusBadge extends StatelessWidget {
  const HomeApplicationStatusBadge({
    super.key,
    required this.status,
    required this.label,
    this.compact = false,
  });

  final HomeApplicationStatus status;
  final String label;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final style = HomeDesignTokens.applicationStatusColors(status);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8.w : 10.w,
        vertical: compact ? 3.5.h : 5.h,
      ),
      decoration: BoxDecoration(
        color: style.bg,
        borderRadius: BorderRadius.circular(AppSizes.radiusRound),
        border: Border.all(color: style.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(style.icon, size: compact ? 11.5.sp : 13.sp, color: style.fg),
          SizedBox(width: 4.w),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyles.caption2.copyWith(
                fontFamily: AppFonts.Poppins,
                color: style.fg,
                fontWeight: FontWeight.w700,
                fontSize: compact ? 10.5.sp : 11.5.sp,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class HomeProjectIdentityAvatar extends StatelessWidget {
  const HomeProjectIdentityAvatar({
    super.key,
    required this.projectName,
    this.imageUrl,
    this.size = 44,
    this.highlighted = false,
  });

  final String projectName;
  final String? imageUrl;
  final double size;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final cleanUrl = imageUrl?.trim() ?? '';
    final initials = WorkspaceTokens.initialsFor(projectName, fallback: 'P');
    final bg = highlighted
        ? AppColors.primaryColor
        : AppColors.lightPurpleColor;
    final fg = highlighted ? AppColors.whiteColor : AppColors.primaryColor;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular((size * 0.3).clamp(10.0, 16.0)),
      ),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      child: cleanUrl.isNotEmpty
          ? CachedNetworkImage(
              imageUrl: cleanUrl,
              fit: BoxFit.cover,
              width: size,
              height: size,
              placeholder: (_, _) =>
                  _AvatarInitials(initials: initials, fg: fg, size: size),
              errorWidget: (_, _, _) =>
                  _AvatarInitials(initials: initials, fg: fg, size: size),
            )
          : _AvatarInitials(initials: initials, fg: fg, size: size),
    );
  }
}

class _AvatarInitials extends StatelessWidget {
  const _AvatarInitials({
    required this.initials,
    required this.fg,
    required this.size,
  });

  final String initials;
  final Color fg;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Text(
      initials,
      style: TextStyles.body.copyWith(
        fontFamily: AppFonts.Poppins,
        color: fg,
        fontWeight: FontWeight.w700,
        fontSize: (size * 0.34).clamp(11.0, 22.0),
      ),
    );
  }
}
