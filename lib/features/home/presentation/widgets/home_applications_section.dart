import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/home/domain/entities/home_summary_entity.dart';
import 'package:t2mna/features/home/presentation/cubit/home_state.dart';
import 'package:t2mna/features/home/presentation/widgets/application_empty_state.dart';
import 'package:t2mna/features/home/presentation/widgets/home_application_card.dart';
import 'package:t2mna/features/home/presentation/widgets/home_design_tokens.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_states.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_tokens.dart';

class HomeApplicationsSection extends StatelessWidget {
  const HomeApplicationsSection({
    super.key,
    required this.stats,
    required this.applications,
    required this.selectedFilter,
    required this.onSelectFilter,
    required this.onApplicationTap,
    this.onViewAllTap,
    this.onExploreTap,
    this.errorMessage,
    this.onRetry,
  });

  final HomeApplicationStats stats;
  final List<HomeApplicationItem> applications;
  final HomeApplicationFilter selectedFilter;
  final ValueChanged<HomeApplicationFilter> onSelectFilter;
  final ValueChanged<HomeApplicationItem> onApplicationTap;
  final VoidCallback? onViewAllTap;
  final VoidCallback? onExploreTap;
  final String? errorMessage;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final visibleApps = applications.take(3).toList();
    final hasMore = applications.length > 3;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HomeSectionHeader(
          eyebrow: 'Your pipeline',
          title: 'My Applications',
          subtitle: 'Stay updated on your opportunities',
          count: stats.total > 0 ? stats.total : null,
          actionLabel: stats.total > 0 && onViewAllTap != null
              ? 'View All'
              : null,
          onActionTap: stats.total > 0 ? onViewAllTap : null,
        ),
        SizedBox(height: 12.h),
        if (errorMessage != null) ...[
          WorkspaceErrorState(
            title: 'Applications Unavailable',
            message: errorMessage!,
            onRetry: onRetry,
          ),
        ] else if (stats.total == 0) ...[
          HomeEmptyExperience(onExploreTap: onExploreTap),
        ] else ...[
          _ApplicationStatusSummaryBar(
            stats: stats,
            selectedFilter: selectedFilter,
            onSelectFilter: onSelectFilter,
          ),
          SizedBox(height: 12.h),
          AnimatedSwitcher(
            duration: WorkspaceTokens.mediumDuration,
            child: visibleApps.isEmpty
                ? WorkspaceEmptyState(
                    key: ValueKey('empty_${selectedFilter.name}'),
                    icon: Icons.filter_list_off_rounded,
                    title: 'No ${_filterLabel(selectedFilter)} applications',
                    subtitle: 'Switch filters to view your other applications.',
                    actionLabel: 'Show All',
                    onAction: () => onSelectFilter(HomeApplicationFilter.all),
                  )
                : Column(
                    key: ValueKey(
                      'list_${selectedFilter.name}_${visibleApps.length}',
                    ),
                    children: [
                      for (var i = 0; i < visibleApps.length; i++) ...[
                        HomeApplicationCard(
                          application: visibleApps[i],
                          featured: i == 0,
                          onTap: () => onApplicationTap(visibleApps[i]),
                        ),
                        if (i < visibleApps.length - 1) SizedBox(height: 10.h),
                      ],
                      if (hasMore && onViewAllTap != null) ...[
                        SizedBox(height: 8.h),
                        Center(
                          child: TextButton.icon(
                            onPressed: onViewAllTap,
                            icon: Icon(
                              Icons.list_alt_rounded,
                              size: 16.sp,
                              color: AppColors.primaryColor,
                            ),
                            label: Text(
                              'View All Applications (${applications.length})',
                              style: TextStyles.caption.copyWith(
                                fontFamily: AppFonts.Poppins,
                                color: AppColors.primaryColor,
                                fontWeight: FontWeight.w600,
                                fontSize: 12.5.sp,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
          ),
        ],
      ],
    );
  }

  static String _filterLabel(HomeApplicationFilter filter) {
    switch (filter) {
      case HomeApplicationFilter.all:
        return '';
      case HomeApplicationFilter.pending:
        return 'pending';
      case HomeApplicationFilter.accepted:
        return 'accepted';
      case HomeApplicationFilter.rejected:
        return 'rejected';
    }
  }
}

class _ApplicationStatusSummaryBar extends StatelessWidget {
  const _ApplicationStatusSummaryBar({
    required this.stats,
    required this.selectedFilter,
    required this.onSelectFilter,
  });

  final HomeApplicationStats stats;
  final HomeApplicationFilter selectedFilter;
  final ValueChanged<HomeApplicationFilter> onSelectFilter;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final semantic = context.appColors;
    return HomeGlassSurface(
      elevated: false,
      radius: 16.r,
      padding: EdgeInsets.all(4.w),
      tintColor: isDark
          ? semantic.surface
          : AppColors.whiteColor.withValues(alpha: 0.78),
      borderColor: isDark
          ? semantic.border
          : AppColors.primaryColor.withValues(alpha: 0.10),
      child: Row(
        children: [
          Expanded(
            child: _CompactSegment(
              label: 'Total',
              count: stats.total,
              selected: selectedFilter == HomeApplicationFilter.all,
              fg: AppColors.primaryColor,
              bg: isDark
                  ? semantic.selectedSurface
                  : AppColors.lightPurpleColor,
              onTap: () => onSelectFilter(HomeApplicationFilter.all),
            ),
          ),
          SizedBox(width: 4.w),
          Expanded(
            child: _CompactSegment(
              label: 'Pending',
              count: stats.pending,
              selected: selectedFilter == HomeApplicationFilter.pending,
              fg: HomeDesignTokens.amberText,
              bg: HomeDesignTokens.amberBg,
              onTap: () => onSelectFilter(HomeApplicationFilter.pending),
            ),
          ),
          SizedBox(width: 4.w),
          Expanded(
            child: _CompactSegment(
              label: 'Accepted',
              count: stats.accepted,
              selected: selectedFilter == HomeApplicationFilter.accepted,
              fg: HomeDesignTokens.greenText,
              bg: HomeDesignTokens.greenBg,
              onTap: () => onSelectFilter(HomeApplicationFilter.accepted),
            ),
          ),
          SizedBox(width: 4.w),
          Expanded(
            child: _CompactSegment(
              label: 'Rejected',
              count: stats.rejected,
              selected: selectedFilter == HomeApplicationFilter.rejected,
              fg: HomeDesignTokens.redText,
              bg: HomeDesignTokens.redBg,
              onTap: () => onSelectFilter(HomeApplicationFilter.rejected),
            ),
          ),
        ],
      ),
    );
  }
}

class _CompactSegment extends StatelessWidget {
  const _CompactSegment({
    required this.label,
    required this.count,
    required this.selected,
    required this.fg,
    required this.bg,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final Color fg;
  final Color bg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final selectedColor = isDark ? context.appColors.selectedSurface : bg;
    return Material(
      color: selected ? selectedColor : Colors.transparent,
      borderRadius: BorderRadius.circular(12.r),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12.r),
        child: AnimatedContainer(
          duration: WorkspaceTokens.fastDuration,
          padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 7.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6.w,
                    height: 6.w,
                    decoration: BoxDecoration(
                      color: fg,
                      shape: BoxShape.circle,
                    ),
                  ),
                  SizedBox(width: 4.w),
                  Text(
                    '$count',
                    style: TextStyles.caption.copyWith(
                      fontFamily: AppFonts.Poppins,
                      color: selected ? fg : context.appColors.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 13.sp,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 1.h),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: TextStyles.caption2.copyWith(
                    fontFamily: AppFonts.Poppins,
                    color: selected ? fg : context.appColors.textSecondary,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    fontSize: 10.sp,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
