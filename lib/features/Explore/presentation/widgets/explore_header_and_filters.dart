import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_assets.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/shared/project_image_resolver.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';

class ExploreHeader extends StatelessWidget {
  const ExploreHeader({
    super.key,
    required this.onFilterTap,
    this.activeFilterCount = 0,
    this.onNotificationsTap,
    this.notificationCount = 0,
  });

  final VoidCallback onFilterTap;
  final int activeFilterCount;
  final VoidCallback? onNotificationsTap;
  final int notificationCount;

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 44.w,
          height: 44.w,
          decoration: BoxDecoration(
            color: semantic.surface,
            borderRadius: BorderRadius.circular(14.r),
            border: Border.all(
              color: AppColors.primaryColor.withValues(alpha: 0.12),
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryColor.withValues(alpha: 0.08),
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          padding: EdgeInsets.all(6.w),
          child: Image.asset(AppAssets.splash, fit: BoxFit.contain),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'TEAMNA DISCOVERY',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyles.caption2.copyWith(
                  fontFamily: AppFonts.Montserrat,
                  color: AppColors.primaryColor.withValues(alpha: 0.78),
                  fontWeight: FontWeight.w700,
                  fontSize: 9.5.sp,
                  letterSpacing: 1.1,
                ),
              ),
              Text(
                'Explore Projects',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyles.headline2.copyWith(
                  fontFamily: AppFonts.Poppins,
                  color: Theme.of(context).colorScheme.onSurface,
                  fontWeight: FontWeight.w700,
                  fontSize: 21.sp,
                  height: 1.15,
                ),
              ),
              SizedBox(height: 2.h),
              Text(
                'Discover teams and open roles ready for your skills',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyles.caption2.copyWith(
                  fontFamily: AppFonts.Poppins,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 11.5.sp,
                ),
              ),
            ],
          ),
        ),
        if (onNotificationsTap != null) ...[
          SizedBox(width: 8.w),
          _HeaderIconButton(
            icon: Icons.notifications_none_rounded,
            tooltip: 'Updates',
            badgeCount: notificationCount,
            onTap: onNotificationsTap!,
          ),
        ],
        SizedBox(width: 8.w),
        _HeaderIconButton(
          icon: Icons.tune_rounded,
          tooltip: 'Filters',
          badgeCount: activeFilterCount,
          badgeColor: AppColors.primaryColor,
          onTap: onFilterTap,
        ),
      ],
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.badgeCount = 0,
    this.badgeColor = AppColors.orangeColor,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final int badgeCount;
  final Color badgeColor;

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    return Semantics(
      button: true,
      label: tooltip,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: semantic.surface,
            borderRadius: BorderRadius.circular(14.r),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(14.r),
              child: Container(
                width: 44.w,
                height: 44.w,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14.r),
                  border: Border.all(
                    color: AppColors.primaryColor.withValues(alpha: 0.10),
                  ),
                ),
                child: Icon(icon, color: AppColors.primaryColor, size: 21.sp),
              ),
            ),
          ),
          if (badgeCount > 0)
            PositionedDirectional(
              top: -4,
              end: -4,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 5.5.w, vertical: 2.h),
                constraints: BoxConstraints(minWidth: 18.w, minHeight: 18.w),
                decoration: BoxDecoration(
                  color: badgeColor,
                  borderRadius: BorderRadius.circular(AppSizes.radiusRound),
                  border: Border.all(color: AppColors.whiteColor, width: 1.5),
                ),
                alignment: Alignment.center,
                child: Text(
                  badgeCount > 9 ? '9+' : '$badgeCount',
                  style: TextStyles.caption2.copyWith(
                    fontFamily: AppFonts.Poppins,
                    color: AppColors.whiteColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 9.5.sp,
                    height: 1.0,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class ExploreSearchBar extends StatelessWidget {
  const ExploreSearchBar({
    super.key,
    required this.controller,
    required this.query,
    required this.onChanged,
    required this.onClear,
    required this.onFilterTap,
    this.activeFilterCount = 0,
  });

  final TextEditingController controller;
  final String query;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final VoidCallback onFilterTap;
  final int activeFilterCount;

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      height: 50.h,
      padding: EdgeInsets.symmetric(horizontal: 14.w),
      decoration: BoxDecoration(
        color: semantic.surface,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: semantic.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryColor.withValues(alpha: 0.055),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(
            Icons.search_rounded,
            color: AppColors.primaryColor,
            size: 21.sp,
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              textInputAction: TextInputAction.search,
              onTapOutside: (_) => FocusScope.of(context).unfocus(),
              style: TextStyles.caption.copyWith(
                fontFamily: AppFonts.Poppins,
                color: Theme.of(context).colorScheme.onSurface,
                fontSize: 13.sp,
              ),
              decoration: InputDecoration(
                hintText: 'Search projects, domains, skills, or stacks...',
                hintStyle: TextStyles.caption2.copyWith(
                  fontFamily: AppFonts.Poppins,
                  color: semantic.hint,
                  fontSize: 12.sp,
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          if (query.trim().isNotEmpty)
            IconButton(
              tooltip: 'Clear search',
              onPressed: onClear,
              padding: EdgeInsets.zero,
              constraints: BoxConstraints(minWidth: 32.w, minHeight: 32.w),
              icon: Icon(
                Icons.close_rounded,
                size: 18.sp,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          Container(
            width: 1,
            height: 22.h,
            margin: EdgeInsets.symmetric(horizontal: 6.w),
            color: AppColors.bordercl,
          ),
          InkWell(
            onTap: onFilterTap,
            borderRadius: BorderRadius.circular(10.r),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 6.h),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.tune_rounded,
                    size: 19.sp,
                    color: activeFilterCount > 0
                        ? AppColors.orangeColor
                        : AppColors.primaryColor,
                  ),
                  if (activeFilterCount > 0) ...[
                    SizedBox(width: 4.w),
                    Text(
                      '$activeFilterCount',
                      style: TextStyles.caption2.copyWith(
                        fontFamily: AppFonts.Poppins,
                        color: AppColors.orangeColor,
                        fontWeight: FontWeight.w700,
                        fontSize: 11.sp,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ExploreDomainFilters extends StatelessWidget {
  const ExploreDomainFilters({
    super.key,
    required this.domains,
    required this.selectedDomain,
    required this.onDomainSelected,
  });

  final List<String> domains;
  final String selectedDomain;
  final ValueChanged<String> onDomainSelected;

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return SizedBox(
      height: 40.h,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: domains.length,
        separatorBuilder: (_, _) => SizedBox(width: 8.w),
        itemBuilder: (_, index) {
          final domain = domains[index];
          final isAll = domain.toLowerCase() == 'all';
          final isSelected =
              selectedDomain.toLowerCase() == domain.toLowerCase();
          final visual = ProjectImageResolver.domainVisual(domain);

          return Semantics(
            button: true,
            selected: isSelected,
            label: isAll ? 'All domains' : '$domain domain filter',
            child: GestureDetector(
              onTap: () => onDomainSelected(domain),
              child: AnimatedContainer(
                duration: disableAnimations
                    ? Duration.zero
                    : const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                padding: EdgeInsets.symmetric(horizontal: 13.w, vertical: 8.h),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primaryColor : semantic.surface,
                  borderRadius: BorderRadius.circular(AppSizes.radiusRound),
                  border: Border.all(
                    color: isSelected
                        ? AppColors.primaryColor
                        : semantic.border,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: AppColors.primaryColor.withValues(
                              alpha: 0.24,
                            ),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isAll ? Icons.apps_rounded : visual.icon,
                      size: 14.sp,
                      color: isSelected
                          ? AppColors.whiteColor
                          : visual.accentColor,
                    ),
                    SizedBox(width: 6.w),
                    Text(
                      domain,
                      style: TextStyles.caption2.copyWith(
                        fontFamily: AppFonts.Poppins,
                        color: isSelected
                            ? AppColors.whiteColor
                            : Theme.of(context).colorScheme.onSurface,
                        fontWeight: isSelected
                            ? FontWeight.w600
                            : FontWeight.w500,
                        fontSize: 12.sp,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
