import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';

class SelectableChipGroup extends StatefulWidget {
  final String title;
  final TextStyle? titleStyle;
  final List<String> items;
  final Set<String> selectedItems;
  final ValueChanged<String> onItemToggle;
  final bool allowOther;
  final bool singleSelect;
  final String otherHintText;

  const SelectableChipGroup({
    super.key,
    required this.title,
    this.titleStyle,
    required this.items,
    required this.selectedItems,
    required this.onItemToggle,
    this.allowOther = true,
    this.singleSelect = false,
    this.otherHintText = 'Type custom option...',
  });

  @override
  State<SelectableChipGroup> createState() => _SelectableChipGroupState();
}

class _SelectableChipGroupState extends State<SelectableChipGroup> {
  final TextEditingController _otherController = TextEditingController();
  bool _isOtherOpen = false;

  bool get _hasCustomSelected {
    final predefinedLower = widget.items
        .map((e) => e.trim().toLowerCase())
        .toSet();
    return widget.selectedItems.any(
      (s) =>
          s.trim().isNotEmpty &&
          !predefinedLower.contains(s.trim().toLowerCase()),
    );
  }

  @override
  void dispose() {
    _otherController.dispose();
    super.dispose();
  }

  void _toggleOther() {
    final nextOpen = !_isOtherOpen;
    setState(() {
      _isOtherOpen = nextOpen;
      if (nextOpen && widget.singleSelect) {
        final currentCustom = widget.selectedItems.firstWhere(
          (s) => !widget.items.any(
            (item) => item.trim().toLowerCase() == s.trim().toLowerCase(),
          ),
          orElse: () => '',
        );
        if (_otherController.text.trim().isEmpty && currentCustom.isNotEmpty) {
          _otherController.text = currentCustom;
        }
        // نشيل تحديد أي اختيار جاهز عند فتح Other في singleSelect
        for (final selected in widget.selectedItems.toList()) {
          final isPredefined = widget.items.any(
            (item) =>
                item.trim().toLowerCase() == selected.trim().toLowerCase(),
          );
          if (isPredefined) {
            widget.onItemToggle(selected);
          }
        }
      }
    });
  }

  void _handlePresetTap(String item) {
    if (_isOtherOpen) {
      setState(() => _isOtherOpen = false);
    }
    widget.onItemToggle(item);
  }

  void _submitCustomValue() {
    final value = _otherController.text.trim();
    if (value.isEmpty) return;

    final existingMatch = [...widget.items, ...widget.selectedItems].firstWhere(
      (e) => e.trim().toLowerCase() == value.toLowerCase(),
      orElse: () => value,
    );

    final isAlreadySelected = widget.selectedItems.any(
      (e) => e.trim().toLowerCase() == existingMatch.trim().toLowerCase(),
    );

    if (!isAlreadySelected || widget.singleSelect) {
      widget.onItemToggle(existingMatch);
    }

    _otherController.clear();
    setState(() {
      if (widget.singleSelect) {
        _isOtherOpen = false;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final normalizedSelected = widget.selectedItems
        .map((e) => e.trim().toLowerCase())
        .where((e) => e.isNotEmpty)
        .toSet();

    // في singleSelect و Other مفتوح، لا نعرض أي شيب جاهزة كأنها مختارة
    final effectiveSelectedLower = (_isOtherOpen && widget.singleSelect)
        ? <String>{}
        : normalizedSelected;

    // العناصر المخصصة تظهر كـ chip إضافية فقط بعد تأكيدها وإغلاق حقل الإدخال (أو في multi-select)
    final customChips = widget.selectedItems
        .where(
          (selected) =>
              selected.trim().isNotEmpty &&
              !widget.items.any(
                (item) =>
                    item.trim().toLowerCase() == selected.trim().toLowerCase(),
              ),
        )
        .toList();

    final isOtherHighlighted =
        _isOtherOpen || (!widget.singleSelect && customChips.isNotEmpty);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.title,
          style:
              widget.titleStyle ??
              TextStyles.caption2.copyWith(
                fontFamily: AppFonts.Poppins,
                color: AppColors.lightPrimaryColor,
                fontWeight: FontWeight.w500,
              ),
        ),
        SizedBox(height: 10.h),
        Wrap(
          spacing: 10.w,
          runSpacing: 10.h,
          children: [
            ...widget.items.map((item) {
              final isSelected = effectiveSelectedLower.contains(
                item.trim().toLowerCase(),
              );
              return GestureDetector(
                onTap: () => _handlePresetTap(item),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: EdgeInsets.symmetric(
                    horizontal: 18.w,
                    vertical: 10.h,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primaryColor
                        : AppColors.whiteColor,
                    borderRadius: BorderRadius.circular(AppSizes.radiusRound),
                    border: Border.all(
                      color: isSelected
                          ? AppColors.primaryColor
                          : AppColors.purple500.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    item,
                    style: TextStyles.caption2.copyWith(
                      fontFamily: AppFonts.Poppins,
                      color: isSelected
                          ? AppColors.whiteColor
                          : AppColors.primaryColor,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.w500,
                    ),
                  ),
                ),
              );
            }),
            if (!widget.singleSelect)
              ...customChips.map((custom) {
                final isSelected = effectiveSelectedLower.contains(
                  custom.trim().toLowerCase(),
                );
                return GestureDetector(
                  onTap: () => _handlePresetTap(custom),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: EdgeInsets.symmetric(
                      horizontal: 18.w,
                      vertical: 10.h,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primaryColor
                          : AppColors.whiteColor,
                      borderRadius: BorderRadius.circular(AppSizes.radiusRound),
                      border: Border.all(
                        color: isSelected
                            ? AppColors.primaryColor
                            : AppColors.purple500.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Text(
                      custom,
                      style: TextStyles.caption2.copyWith(
                        fontFamily: AppFonts.Poppins,
                        color: isSelected
                            ? AppColors.whiteColor
                            : AppColors.primaryColor,
                        fontWeight: isSelected
                            ? FontWeight.w600
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                );
              }),
            if (widget.allowOther)
              GestureDetector(
                onTap: _toggleOther,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: EdgeInsets.symmetric(
                    horizontal: 16.w,
                    vertical: 10.h,
                  ),
                  decoration: BoxDecoration(
                    color: isOtherHighlighted
                        ? AppColors.orangeColor
                        : AppColors.whiteColor,
                    borderRadius: BorderRadius.circular(AppSizes.radiusRound),
                    border: Border.all(
                      color: AppColors.orangeColor.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _isOtherOpen ? Icons.close_rounded : Icons.add_rounded,
                        size: 16.sp,
                        color: isOtherHighlighted
                            ? AppColors.whiteColor
                            : AppColors.orangeColor,
                      ),
                      SizedBox(width: 4.w),
                      Text(
                        widget.singleSelect &&
                                _hasCustomSelected &&
                                !_isOtherOpen
                            ? 'Other (${customChips.first})'
                            : 'Other',
                        style: TextStyles.caption2.copyWith(
                          fontFamily: AppFonts.Poppins,
                          color: isOtherHighlighted
                              ? AppColors.whiteColor
                              : AppColors.orangeColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        if (widget.allowOther && _isOtherOpen) ...[
          SizedBox(height: 12.h),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _otherController,
                  autofocus: true,
                  onSubmitted: (_) => _submitCustomValue(),
                  style: TextStyles.caption.copyWith(
                    fontFamily: AppFonts.Poppins,
                    color: context.appColors.textPrimary,
                  ),
                  decoration: InputDecoration(
                    hintText: widget.otherHintText,
                    hintStyle: TextStyles.caption.copyWith(
                      fontFamily: AppFonts.Poppins,
                      color: AppColors.blurcl,
                    ),
                    filled: true,
                    fillColor: context.appColors.inputBackground,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 14.w,
                      vertical: 12.h,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppSizes.radiusLg),
                      borderSide: BorderSide(
                        color: context.appColors.inputBorder,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppSizes.radiusLg),
                      borderSide: BorderSide(
                        color: context.appColors.inputBorder,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppSizes.radiusLg),
                      borderSide: BorderSide(color: context.appColors.selected),
                    ),
                  ),
                ),
              ),
              SizedBox(width: 8.w),
              InkWell(
                onTap: _submitCustomValue,
                borderRadius: BorderRadius.circular(AppSizes.radiusLg),
                child: Container(
                  width: 46.w,
                  height: 46.w,
                  decoration: BoxDecoration(
                    color: AppColors.orangeColor,
                    borderRadius: BorderRadius.circular(AppSizes.radiusLg),
                  ),
                  child: Icon(
                    Icons.check_rounded,
                    color: AppColors.whiteColor,
                    size: 20.sp,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
