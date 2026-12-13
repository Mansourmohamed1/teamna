import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';

class WorkspaceTabs extends StatefulWidget {
  final int selectedIndex;
  final ValueChanged<int> onChanged;
  final List<String> labels;
  final List<IconData>? icons;
  final Map<int, int> badgeCounts;

  const WorkspaceTabs({
    super.key,
    required this.selectedIndex,
    required this.onChanged,
    this.labels = const [
      'Overview',
      'Applications',
      'Team',
      'Tasks',
      'Handoffs',
    ],
    this.icons,
    this.badgeCounts = const {},
  });

  @override
  State<WorkspaceTabs> createState() => _WorkspaceTabsState();
}

class _WorkspaceTabsState extends State<WorkspaceTabs> {
  late final ScrollController _controller;
  final List<GlobalKey> _tabKeys = [];

  @override
  void initState() {
    super.initState();
    _controller = ScrollController();
    _syncKeys();
    WidgetsBinding.instance.addPostFrameCallback((_) => _revealSelected());
  }

  @override
  void didUpdateWidget(covariant WorkspaceTabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncKeys();
    if (oldWidget.selectedIndex != widget.selectedIndex ||
        oldWidget.labels.length != widget.labels.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _revealSelected());
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _syncKeys() {
    while (_tabKeys.length < widget.labels.length) {
      _tabKeys.add(GlobalKey());
    }
    if (_tabKeys.length > widget.labels.length) {
      _tabKeys.removeRange(widget.labels.length, _tabKeys.length);
    }
  }

  void _revealSelected() {
    if (!mounted ||
        widget.selectedIndex < 0 ||
        widget.selectedIndex >= _tabKeys.length) {
      return;
    }
    final selectedContext = _tabKeys[widget.selectedIndex].currentContext;
    if (selectedContext != null) {
      Scrollable.ensureVisible(
        selectedContext,
        alignment: 0.5,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: semantic.surface,
        border: Border(
          bottom: BorderSide(
            color: AppColors.primaryColor.withValues(alpha: 0.08),
          ),
        ),
      ),
      child: SingleChildScrollView(
        controller: _controller,
        scrollDirection: Axis.horizontal,
        padding: EdgeInsetsDirectional.fromSTEB(14.w, 6.h, 14.w, 10.h),
        child: Row(
          children: List.generate(widget.labels.length, (index) {
            final active = widget.selectedIndex == index;
            final icon = widget.icons != null && index < widget.icons!.length
                ? widget.icons![index]
                : null;
            final badgeCount = widget.badgeCounts[index] ?? 0;

            return Padding(
              key: _tabKeys[index],
              padding: EdgeInsetsDirectional.only(end: 8.w),
              child: Semantics(
                selected: active,
                button: true,
                label: '${widget.labels[index]} tab',
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => widget.onChanged(index),
                    borderRadius: BorderRadius.circular(13.r),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOutCubic,
                      padding: EdgeInsets.symmetric(
                        horizontal: 13.w,
                        vertical: 8.h,
                      ),
                      decoration: BoxDecoration(
                        color: active
                            ? AppColors.primaryColor
                            : context.appColors.elevatedSurface,
                        borderRadius: BorderRadius.circular(13.r),
                        border: Border.all(
                          color: active
                              ? AppColors.primaryColor
                              : AppColors.primaryColor.withValues(alpha: 0.08),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (icon != null) ...[
                            Icon(
                              icon,
                              size: 15.sp,
                              color: active
                                  ? AppColors.whiteColor
                                  : Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                            ),
                            SizedBox(width: 6.w),
                          ],
                          Text(
                            widget.labels[index],
                            style: TextStyles.caption2.copyWith(
                              fontFamily: AppFonts.Poppins,
                              color: active
                                  ? AppColors.whiteColor
                                  : Theme.of(context).colorScheme.onSurface,
                              fontWeight: active
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                              fontSize: 12.sp,
                            ),
                          ),
                          if (badgeCount > 0) ...[
                            SizedBox(width: 6.w),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 6.w,
                                vertical: 1.h,
                              ),
                              decoration: BoxDecoration(
                                color: active
                                    ? AppColors.orangeColor
                                    : AppColors.primaryColor,
                                borderRadius: BorderRadius.circular(
                                  AppSizes.radiusRound,
                                ),
                              ),
                              child: Text(
                                '$badgeCount',
                                style: TextStyles.caption2.copyWith(
                                  fontFamily: AppFonts.Poppins,
                                  color: AppColors.whiteColor,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 10.sp,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}
