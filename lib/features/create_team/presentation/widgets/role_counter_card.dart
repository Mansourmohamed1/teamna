import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/features/create_team/domain/entities/team_role_entity.dart';

class RoleCounterCard extends StatelessWidget {
  final TeamRoleEntity role;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final VoidCallback? onRemove;
  final VoidCallback? onEdit;

  const RoleCounterCard({
    super.key,
    required this.role,
    required this.onIncrement,
    required this.onDecrement,
    this.onRemove,
    this.onEdit,
  });

  IconData getIcon(String category) {
    switch (category) {
      case 'backend':
        return Icons.dns_outlined;
      case 'design':
        return Icons.edit_outlined;
      case 'qa':
        return Icons.bug_report_outlined;
      default:
        return Icons.code_rounded;
    }
  }

  Color _getIconColor(String category) {
    switch (category) {
      case 'backend':
        return AppColors.orangeColor;
      case 'design':
        return AppColors.redColor;
      case 'qa':
        return AppColors.greenColor;
      default:
        return AppColors.primaryColor;
    }
  }

  Color _getBgColor(String category) {
    switch (category) {
      case 'backend':
        return AppColors.yellowColor;
      case 'design':
        return AppColors.lighRedColor;
      case 'qa':
        return AppColors.lightGreenColor;
      default:
        return AppColors.purple500.withValues(alpha: 0.14);
    }
  }
  // ========================================================

  @override
  Widget build(BuildContext context) {
    final bool isSelected = role.count > 0;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusXl),
        border: Border.all(
          color: isSelected
              ? Theme.of(context).colorScheme.primary
              : Theme.of(context).colorScheme.outline,
          width: isSelected ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42.w,
                height: 42.w,
                decoration: BoxDecoration(
                  color: _getBgColor(role.category),
                  borderRadius: BorderRadius.circular(AppSizes.radiusLg),
                ),
                child: Icon(
                  getIcon(role.category),
                  color: _getIconColor(role.category),
                  size: AppSizes.iconMedium.sp,
                ),
              ),
              SizedBox(width: AppSizes.md.w),
              Expanded(
                child: Wrap(
                  spacing: 6.w,
                  runSpacing: 4.h,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      role.title,
                      style: TextStyles.caption.copyWith(
                        fontFamily: AppFonts.Poppins,
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 7.w,
                        vertical: 2.h,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.lightPurpleColor,
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                      child: Text(
                        role.sourceLabel,
                        style: TextStyles.caption2.copyWith(
                          fontFamily: AppFonts.Poppins,
                          fontSize: 9.5.sp,
                          color: AppColors.primaryColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (onEdit != null)
                IconButton(
                  onPressed: onEdit,
                  icon: Icon(
                    Icons.edit_outlined,
                    size: 18.sp,
                    color: AppColors.primaryColor,
                  ),
                  tooltip: 'Edit role & skills',
                  padding: EdgeInsets.zero,
                  constraints: BoxConstraints.tightFor(
                    width: 34.w,
                    height: 34.w,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
              if (onRemove != null)
                IconButton(
                  onPressed: onRemove,
                  icon: const Icon(Icons.close_rounded),
                  iconSize: 16.sp,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  padding: EdgeInsets.zero,
                  constraints: BoxConstraints.tightFor(
                    width: 34.w,
                    height: 34.w,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
          SizedBox(height: 10.h),
          Row(
            children: [
              Expanded(
                child: Text(
                  role.skills.isEmpty
                      ? role.subtitle
                      : '${role.skills.length} skills · ${role.skills.take(2).map((s) => s.name).join(', ')}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyles.caption2.copyWith(
                    fontFamily: AppFonts.Poppins,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              SizedBox(width: 8.w),
              _CounterCircleButton(
                icon: Icons.remove,
                onTap: isSelected ? onDecrement : null,
                backgroundColor: Theme.of(context).colorScheme.surface,
                iconColor: isSelected
                    ? AppColors.lightPrimaryColor
                    : AppColors.blurcl,
                hasBorder: true,
              ),
              SizedBox(width: 10.w),
              ConstrainedBox(
                constraints: BoxConstraints(minWidth: 22.w),
                child: Text(
                  '${role.count}',
                  textAlign: TextAlign.center,
                  style: TextStyles.caption.copyWith(
                    fontFamily: AppFonts.Poppins,
                    color: isSelected
                        ? Theme.of(context).colorScheme.onSurface
                        : Theme.of(context).colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              SizedBox(width: 10.w),
              _CounterCircleButton(
                icon: Icons.add,
                onTap: onIncrement,
                backgroundColor: isSelected
                    ? AppColors.primaryColor
                    : AppColors.purple500.withValues(alpha: 0.2),
                iconColor: isSelected
                    ? AppColors.whiteColor
                    : AppColors.primaryColor,
                hasBorder: false,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CounterCircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final Color backgroundColor;
  final Color iconColor;
  final bool hasBorder;

  const _CounterCircleButton({
    required this.icon,
    required this.onTap,
    required this.backgroundColor,
    required this.iconColor,
    required this.hasBorder,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSizes.radiusRound),
      child: Container(
        width: 30.w,
        height: 30.w,
        decoration: BoxDecoration(
          color: backgroundColor,
          shape: BoxShape.circle,
          border: hasBorder
              ? Border.all(color: Theme.of(context).colorScheme.outline)
              : null,
        ),
        child: Icon(icon, size: AppSizes.iconSmall.sp, color: iconColor),
      ),
    );
  }
}
