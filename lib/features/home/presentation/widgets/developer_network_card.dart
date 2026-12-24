import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/home/domain/entities/home_summary_entity.dart';
import 'package:t2mna/features/home/presentation/widgets/developer_discovery_card.dart';

/// Shared compact, premium developer card used in Home's People You Should Meet
/// carousel and the Discover Developers screen.
class DeveloperNetworkCard extends StatefulWidget {
  const DeveloperNetworkCard({
    super.key,
    required this.person,
    required this.onProfile,
    this.onMessage,
    this.onInvite,
    this.onProjects,
    this.compact = false,
  });

  final HomePersonRecommendation person;
  final VoidCallback onProfile;
  final VoidCallback? onMessage;
  final VoidCallback? onInvite;
  final VoidCallback? onProjects;
  final bool compact;

  @override
  State<DeveloperNetworkCard> createState() => _DeveloperNetworkCardState();
}

class _DeveloperNetworkCardState extends State<DeveloperNetworkCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final person = widget.person;
    final bio = person.bio.trim().isNotEmpty ? person.bio.trim() : person.reason.trim();
    final radius = BorderRadius.circular(20.r);

    final actionButtons = <Widget>[
      if (widget.onMessage != null)
        _CardActionButton(
          label: ar ? 'إرسال رسالة' : 'Message',
          icon: Icons.chat_bubble_outline_rounded,
          onPressed: widget.onMessage!,
          filled: true,
        ),
      _CardActionButton(
        label: ar ? 'الملف الشخصي' : 'View profile',
        icon: Icons.person_outline_rounded,
        onPressed: widget.onProfile,
      ),
      if (widget.onInvite != null)
        _CardActionButton(
          label: ar ? 'دعوة' : 'Invite',
          icon: Icons.person_add_alt_1_outlined,
          onPressed: widget.onInvite!,
        ),
      if (widget.onProjects != null)
        _CardActionButton(
          label: ar ? 'المشاريع' : 'Projects',
          icon: Icons.work_outline_rounded,
          onPressed: widget.onProjects!,
        ),
    ];

    final card = Container(
      decoration: BoxDecoration(
        color: isDark
            ? semantic.card
            : AppColors.whiteColor.withValues(alpha: 0.94),
        borderRadius: radius,
        border: Border.all(
          color: isDark
              ? semantic.border
              : AppColors.primaryColor.withValues(alpha: 0.10),
        ),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: AppColors.primaryColor.withValues(alpha: 0.065),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Soft purple-tinted identity header band.
          InkWell(
            onTap: widget.onProfile,
            onTapDown: (_) {
              if (!_pressed) setState(() => _pressed = true);
            },
            onTapUp: (_) {
              if (_pressed) setState(() => _pressed = false);
            },
            onTapCancel: () {
              if (_pressed) setState(() => _pressed = false);
            },
            child: Container(
              padding: EdgeInsets.fromLTRB(
                14.w,
                widget.compact ? 12.h : 13.h,
                14.w,
                widget.compact ? 10.h : 11.h,
              ),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: AlignmentDirectional.topStart,
                  end: AlignmentDirectional.bottomEnd,
                  colors: isDark
                      ? [
                          colors.primaryContainer.withValues(alpha: 0.55),
                          semantic.card,
                        ]
                      : [
                          AppColors.lightPurpleColor.withValues(alpha: 0.92),
                          AppColors.lightPurpleColor.withValues(alpha: 0.25),
                        ],
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          colors.primary.withValues(alpha: 0.72),
                          AppColors.purple500.withValues(alpha: 0.35),
                        ],
                      ),
                    ),
                    child: DeveloperAvatar(
                      initials: person.initials,
                      photoUrl: person.photoUrl,
                      size: widget.compact ? 42 : 46,
                    ),
                  ),
                  SizedBox(width: 11.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          person.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyles.subtitle.copyWith(
                            fontFamily: AppFonts.Poppins,
                            color: semantic.textPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: widget.compact ? 14.sp : 14.5.sp,
                            height: 1.2,
                          ),
                        ),
                        if (person.primaryRole.trim().isNotEmpty) ...[
                          SizedBox(height: 2.h),
                          Text(
                            person.primaryRole.trim(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyles.caption2.copyWith(
                              fontFamily: AppFonts.Poppins,
                              color: colors.primary,
                              fontWeight: FontWeight.w600,
                              fontSize: 11.5.sp,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (person.experienceLevel.trim().isNotEmpty) ...[
                    SizedBox(width: 8.w),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8.w,
                        vertical: 3.h,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? semantic.surface
                            : AppColors.whiteColor.withValues(alpha: 0.88),
                        borderRadius: BorderRadius.circular(
                          AppSizes.radiusRound,
                        ),
                        border: Border.all(
                          color: colors.primary.withValues(alpha: 0.18),
                        ),
                      ),
                      child: Text(
                        person.experienceLevel.trim(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyles.caption2.copyWith(
                          fontFamily: AppFonts.Poppins,
                          color: colors.primary,
                          fontWeight: FontWeight.w600,
                          fontSize: 10.sp,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          // Body: concise bio + refined skill pills + compact actions.
          Padding(
            padding: EdgeInsets.fromLTRB(
              14.w,
              bio.isNotEmpty || person.skills.isNotEmpty ? 9.h : 4.h,
              14.w,
              10.h,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (bio.isNotEmpty) ...[
                  Text(
                    bio,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyles.caption2.copyWith(
                      fontFamily: AppFonts.Poppins,
                      color: semantic.textSecondary,
                      fontSize: 11.5.sp,
                      height: 1.38,
                    ),
                  ),
                  SizedBox(height: person.skills.isNotEmpty ? 8.h : 4.h),
                ],
                if (person.skills.isNotEmpty) ...[
                  Wrap(
                    spacing: 5.w,
                    runSpacing: 5.h,
                    children: [
                      for (final skill in person.skills.take(3))
                        ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: 132.w),
                          child: _CompactSkillPill(label: skill),
                        ),
                      if (person.skills.length > 3)
                        _CompactSkillPill(
                          label: '+${person.skills.length - 3}',
                          muted: true,
                        ),
                    ],
                  ),
                ],
                SizedBox(height: 9.h),
                Divider(height: 1, color: semantic.divider.withValues(alpha: 0.7)),
                SizedBox(height: 6.h),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < actionButtons.length; i++) ...[
                        if (i > 0) const SizedBox(width: 2),
                        actionButtons[i],
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    if (disableAnimations) return card;
    return AnimatedScale(
      scale: _pressed ? 0.985 : 1.0,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOutCubic,
      child: card,
    );
  }
}

class _CompactSkillPill extends StatelessWidget {
  const _CompactSkillPill({required this.label, this.muted = false});

  final String label;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.5.w, vertical: 3.h),
      decoration: BoxDecoration(
        color: muted
            ? (isDark ? semantic.elevatedSurface : AppColors.accentColor)
            : semantic.selectedSurface,
        borderRadius: BorderRadius.circular(AppSizes.radiusRound),
        border: muted
            ? null
            : Border.all(
                color: colors.primary.withValues(alpha: isDark ? 0.25 : 0.12),
              ),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyles.caption2.copyWith(
          fontFamily: AppFonts.Poppins,
          color: muted ? semantic.textSecondary : colors.primary,
          fontWeight: FontWeight.w600,
          fontSize: 10.sp,
          height: 1.2,
        ),
      ),
    );
  }
}

class _CardActionButton extends StatelessWidget {
  const _CardActionButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.filled = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    final colors = Theme.of(context).colorScheme;
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        backgroundColor: filled ? semantic.selectedSurface : Colors.transparent,
        foregroundColor: filled ? colors.primary : semantic.textPrimary,
        padding: EdgeInsets.symmetric(horizontal: filled ? 7 : 4, vertical: 5),
        minimumSize: const Size(0, 32),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusRound),
          side: filled
              ? BorderSide(color: colors.primary.withValues(alpha: 0.14))
              : BorderSide.none,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 13,
            color: filled ? colors.primary : semantic.textSecondary,
          ),
          const SizedBox(width: 3),
          Text(
            label,
            maxLines: 1,
            style: TextStyles.caption2.copyWith(
              fontFamily: AppFonts.Poppins,
              color: filled ? colors.primary : semantic.textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 10.5,
            ),
          ),
        ],
      ),
    );
  }
}
