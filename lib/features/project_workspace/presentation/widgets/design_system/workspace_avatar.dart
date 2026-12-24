import 'package:t2mna/core/shared/widgets/profile_photo_preview.dart';

import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_tokens.dart';

class WorkspaceAvatarData {
  const WorkspaceAvatarData({required this.name, this.initials, this.photoUrl});

  final String name;
  final String? initials;
  final String? photoUrl;
}

class WorkspaceAvatar extends StatelessWidget {
  const WorkspaceAvatar({
    super.key,
    required this.name,
    this.initials,
    this.photoUrl,
    this.size = 44,
    this.isVerified = false,
    this.backgroundColor,
    this.foregroundColor,
    this.borderColor,
    this.borderWidth = 0,
  });

  final String name;
  final String? initials;
  final String? photoUrl;
  final double size;
  final bool isVerified;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final Color? borderColor;
  final double borderWidth;

  @override
  Widget build(BuildContext context) {
    final resolvedPhoto = photoUrl?.trim() ?? '';
    final resolvedInitials = (initials != null && initials!.trim().isNotEmpty)
        ? initials!.trim()
        : WorkspaceTokens.initialsFor(name);
    final bg = backgroundColor ?? AppColors.lightPurpleColor;
    final fg = foregroundColor ?? AppColors.primaryColor;

    final avatarContent = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        border: borderWidth > 0
            ? Border.all(
                color: borderColor ?? AppColors.whiteColor,
                width: borderWidth,
              )
            : null,
      ),
      child: ClipOval(
        child: resolvedPhoto.isNotEmpty
            ? CachedNetworkImage(
                imageUrl: resolvedPhoto,
                fit: BoxFit.cover,
                memCacheWidth: (size * 3).round(),
                memCacheHeight: (size * 3).round(),
                placeholder: (_, _) => _InitialsFallback(
                  initials: resolvedInitials,
                  backgroundColor: bg,
                  foregroundColor: fg,
                  size: size,
                ),
                errorWidget: (_, _, _) => _InitialsFallback(
                  initials: resolvedInitials,
                  backgroundColor: bg,
                  foregroundColor: fg,
                  size: size,
                ),
              )
            : _InitialsFallback(
                initials: resolvedInitials,
                backgroundColor: bg,
                foregroundColor: fg,
                size: size,
              ),
      ),
    );

    final avatar = ProfilePhotoPreview(
      photoUrl: resolvedPhoto,
      child: avatarContent,
    );
    if (!isVerified) return avatar;

    final badgeSize = (size * 0.34).clamp(14.0, 22.0);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        avatar,
        PositionedDirectional(
          end: -1,
          bottom: -1,
          child: Container(
            width: badgeSize,
            height: badgeSize,
            decoration: BoxDecoration(
              color: AppColors.greenColor,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.whiteColor, width: 1.8),
            ),
            child: Icon(
              Icons.check_rounded,
              size: badgeSize * 0.62,
              color: AppColors.whiteColor,
            ),
          ),
        ),
      ],
    );
  }
}

class _InitialsFallback extends StatelessWidget {
  const _InitialsFallback({
    required this.initials,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.size,
  });

  final String initials;
  final Color backgroundColor;
  final Color foregroundColor;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: backgroundColor,
      alignment: Alignment.center,
      child: Text(
        initials,
        style: TextStyles.caption.copyWith(
          fontFamily: AppFonts.Poppins,
          color: foregroundColor,
          fontWeight: FontWeight.w700,
          fontSize: (size * 0.34).clamp(10.0, 26.0),
        ),
      ),
    );
  }
}

class WorkspaceAvatarStack extends StatelessWidget {
  const WorkspaceAvatarStack({
    super.key,
    required this.avatars,
    this.maxVisible = 4,
    this.avatarSize,
  });

  final List<WorkspaceAvatarData> avatars;
  final int maxVisible;
  final double? avatarSize;

  static const _bgPalette = [
    Color(0xFFECE4FA),
    Color(0xFFFFE6D1),
    Color(0xFFD8F1E9),
    Color(0xFFDCE9FC),
    Color(0xFFFBEEC8),
  ];

  @override
  Widget build(BuildContext context) {
    if (avatars.isEmpty) return const SizedBox.shrink();
    final visible = avatars.take(maxVisible).toList();
    final overflow = math.max(0, avatars.length - visible.length);
    final size = avatarSize ?? 30.w;
    final overlap = size * 0.68;
    final totalSlots = visible.length + (overflow > 0 ? 1 : 0);
    final width = size + (totalSlots - 1) * overlap;

    return SizedBox(
      width: width,
      height: size,
      child: Stack(
        children: [
          for (var i = 0; i < visible.length; i++)
            PositionedDirectional(
              start: i * overlap,
              child: WorkspaceAvatar(
                name: visible[i].name,
                initials: visible[i].initials,
                photoUrl: visible[i].photoUrl,
                size: size,
                backgroundColor: _bgPalette[i % _bgPalette.length],
                borderColor: AppColors.whiteColor,
                borderWidth: 2,
              ),
            ),
          if (overflow > 0)
            PositionedDirectional(
              start: visible.length * overlap,
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  color: AppColors.primaryColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.whiteColor, width: 2),
                ),
                alignment: Alignment.center,
                child: Text(
                  '+$overflow',
                  style: TextStyles.caption2.copyWith(
                    fontFamily: AppFonts.Poppins,
                    color: AppColors.whiteColor,
                    fontWeight: FontWeight.w700,
                    fontSize: (size * 0.32).clamp(9.0, 12.0),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
