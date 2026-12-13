import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_tokens.dart';

class WorkspaceSearchField extends StatelessWidget {
  const WorkspaceSearchField({
    super.key,
    required this.hintText,
    required this.onChanged,
    this.controller,
    this.query = '',
    this.onClear,
    this.onFilterTap,
    this.hasActiveFilter = false,
  });

  final String hintText;
  final ValueChanged<String> onChanged;
  final TextEditingController? controller;
  final String query;
  final VoidCallback? onClear;
  final VoidCallback? onFilterTap;
  final bool hasActiveFilter;

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    final effectiveQuery = controller?.text ?? query;
    return Row(
      children: [
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: semantic.inputBackground,
              borderRadius: BorderRadius.circular(15.r),
              border: Border.all(color: semantic.inputBorder),
              boxShadow: [
                BoxShadow(
                  color: Theme.of(context).colorScheme.shadow
                      .withValues(alpha: 0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              style: WorkspaceTokens.bodyStyle(
                context: context,
                color: semantic.textPrimary,
                fontSize: 13.5.sp,
              ),
              decoration: InputDecoration(
                hintText: hintText,
                hintStyle: WorkspaceTokens.captionStyle(
                  context: context,
                  color: semantic.hint,
                  fontSize: 13.sp,
                ),
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: semantic.textSecondary,
                  size: 20.sp,
                ),
                suffixIcon: effectiveQuery.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        onPressed: () {
                          controller?.clear();
                          onClear?.call();
                          onChanged('');
                        },
                        icon: Icon(
                          Icons.close_rounded,
                          size: 18.sp,
                          color: semantic.textSecondary,
                        ),
                      ),
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 14.w,
                  vertical: 12.h,
                ),
              ),
            ),
          ),
        ),
        if (onFilterTap != null) ...[
          SizedBox(width: 8.w),
          Material(
            color: hasActiveFilter ? AppColors.primaryColor : semantic.surface,
            borderRadius: BorderRadius.circular(15.r),
            child: InkWell(
              onTap: onFilterTap,
              borderRadius: BorderRadius.circular(15.r),
              child: Container(
                width: 46.w,
                height: 46.w,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(15.r),
                  border: Border.all(
                    color: hasActiveFilter
                        ? AppColors.primaryColor
                        : semantic.border,
                  ),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Icon(
                      Icons.tune_rounded,
                      size: 20.sp,
                      color: hasActiveFilter
                          ? AppColors.whiteColor
                          : AppColors.primaryColor,
                    ),
                    if (hasActiveFilter)
                      PositionedDirectional(
                        top: 9.h,
                        end: 9.w,
                        child: Container(
                          width: 7.w,
                          height: 7.w,
                          decoration: const BoxDecoration(
                            color: AppColors.orangeColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class WorkspaceFilterItem<T> {
  const WorkspaceFilterItem({
    required this.value,
    required this.label,
    this.count,
    this.dotColor,
  });

  final T value;
  final String label;
  final int? count;
  final Color? dotColor;
}

class WorkspaceFilterPillBar<T> extends StatelessWidget {
  const WorkspaceFilterPillBar({
    super.key,
    required this.items,
    required this.selectedValue,
    required this.onSelected,
    this.padding,
  });

  final List<WorkspaceFilterItem<T>> items;
  final T selectedValue;
  final ValueChanged<T> onSelected;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 38.h,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: padding ?? EdgeInsets.zero,
        itemCount: items.length,
        separatorBuilder: (_, _) => SizedBox(width: 8.w),
        itemBuilder: (context, index) {
          final item = items[index];
          final selected = item.value == selectedValue;
          return Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => onSelected(item.value),
              borderRadius: BorderRadius.circular(AppSizes.radiusRound),
              child: AnimatedContainer(
                duration: WorkspaceTokens.fastDuration,
                curve: Curves.easeOutCubic,
                padding: EdgeInsets.symmetric(horizontal: 13.w, vertical: 7.h),
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.primaryColor
                      : context.appColors.surface,
                  borderRadius: BorderRadius.circular(AppSizes.radiusRound),
                  border: Border.all(
                    color: selected
                        ? AppColors.primaryColor
                        : context.appColors.border,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (item.dotColor != null) ...[
                      Container(
                        width: 7.w,
                        height: 7.w,
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.whiteColor
                              : item.dotColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      SizedBox(width: 6.w),
                    ],
                    Text(
                      item.label,
                      style: TextStyles.caption2.copyWith(
                        fontFamily: AppFonts.Poppins,
                        color: selected
                            ? AppColors.whiteColor
                            : context.appColors.textPrimary,
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w500,
                        fontSize: 12.sp,
                      ),
                    ),
                    if (item.count != null) ...[
                      SizedBox(width: 6.w),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 6.w,
                          vertical: 1.h,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.whiteColor.withValues(alpha: 0.2)
                              : AppColors.lightPurpleColor,
                          borderRadius: BorderRadius.circular(
                            AppSizes.radiusRound,
                          ),
                        ),
                        child: Text(
                          '${item.count}',
                          style: TextStyles.caption2.copyWith(
                            fontFamily: AppFonts.Poppins,
                            color: selected
                                ? AppColors.whiteColor
                                : AppColors.primaryColor,
                            fontWeight: FontWeight.w700,
                            fontSize: 10.5.sp,
                          ),
                        ),
                      ),
                    ],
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

class WorkspaceTextField extends StatelessWidget {
  const WorkspaceTextField({
    super.key,
    required this.controller,
    required this.label,
    this.hintText,
    this.maxLines = 1,
    this.minLines,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.sentences,
    this.prefixIcon,
    this.enabled = true,
  });

  final TextEditingController controller;
  final String label;
  final String? hintText;
  final int maxLines;
  final int? minLines;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final IconData? prefixIcon;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: WorkspaceTokens.captionStyle(
            context: context,
            color: semantic.textPrimary,
            fontWeight: FontWeight.w600,
            fontSize: 12.sp,
          ),
        ),
        SizedBox(height: 6.h),
        TextField(
          controller: controller,
          maxLines: maxLines,
          minLines: minLines,
          enabled: enabled,
          keyboardType: keyboardType,
          textCapitalization: textCapitalization,
          style: WorkspaceTokens.bodyStyle(
            context: context,
            color: semantic.textPrimary,
            fontSize: 13.5.sp,
          ),
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: WorkspaceTokens.captionStyle(
              context: context,
              color: semantic.hint,
              fontSize: 12.5.sp,
            ),
            prefixIcon: prefixIcon != null
                ? Icon(prefixIcon, size: 18.sp, color: semantic.textSecondary)
                : null,
            filled: true,
            fillColor: semantic.inputBackground,
            contentPadding: EdgeInsets.symmetric(
              horizontal: 14.w,
              vertical: 13.h,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14.r),
              borderSide: BorderSide(color: semantic.inputBorder),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14.r),
              borderSide: BorderSide(color: semantic.inputBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14.r),
              borderSide: const BorderSide(
                color: AppColors.primaryColor,
                width: 1.4,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
