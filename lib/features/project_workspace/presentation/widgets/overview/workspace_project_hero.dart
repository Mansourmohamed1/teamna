import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_ui.dart';

/// Organized project overview summary card covering description, recruitment,
/// timeline/commitment, and technology stack using real project data only.
class WorkspaceProjectHero extends StatefulWidget {
  const WorkspaceProjectHero({
    super.key,
    required this.project,
    required this.currentUserRoleLabel,
    required this.isLeader,
  });

  final ProjectWorkspaceModel project;
  final String currentUserRoleLabel;
  final bool isLeader;

  @override
  State<WorkspaceProjectHero> createState() => _WorkspaceProjectHeroState();
}

class _WorkspaceProjectHeroState extends State<WorkspaceProjectHero> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final project = widget.project;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final semantic = context.appColors;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final description = project.problemStatement.trim();
    final domain = WorkspaceTokens.formatLabel(project.domainId);
    final term = WorkspaceTokens.formatLabel(project.commitment.term);
    final weeks = project.commitment.durationWeeks;
    final hours = project.commitment.weeklyHours;
    final openSeats = project.totalOpenSeats;
    final recruitment = project.effectiveRecruitmentStateAt(
      DateTime.now().toUtc(),
    );
    final deadline = project.recruitmentDeadline;
    final tech = project.techStack
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toSet();

    final (recLabel, recColor) = switch (recruitment) {
      EffectiveRecruitmentState.open => (
        ar ? 'التقديم مفتوح' : 'Recruiting',
        semantic.success,
      ),
      EffectiveRecruitmentState.scheduled => (
        ar ? 'التقديم مجدول' : 'Scheduled',
        colors.primary,
      ),
      EffectiveRecruitmentState.paused => (
        ar ? 'التقديم متوقف' : 'Paused',
        semantic.warning,
      ),
      EffectiveRecruitmentState.closed => (
        ar ? 'التقديم مغلق' : 'Closed',
        semantic.textSecondary,
      ),
    };

    return WorkspaceSurface(
      elevated: true,
      padding: EdgeInsets.all(16.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34.w,
                height: 34.w,
                decoration: BoxDecoration(
                  color: semantic.selectedSurface,
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Icon(
                  Icons.subject_rounded,
                  color: colors.primary,
                  size: 19.sp,
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Text(
                  ar ? 'عن المشروع' : 'About the project',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: semantic.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 15.5.sp,
                  ),
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: recColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(AppSizes.radiusRound),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: recColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      recLabel,
                      style: TextStyles.caption2.copyWith(
                        fontFamily: AppFonts.Poppins,
                        color: recColor,
                        fontWeight: FontWeight.w700,
                        fontSize: 10.5.sp,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (description.isNotEmpty) ...[
            SizedBox(height: 10.h),
            Text(
              description,
              maxLines: _expanded ? null : 3,
              overflow: _expanded
                  ? TextOverflow.visible
                  : TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: semantic.textSecondary,
                height: 1.48,
                fontSize: 13.sp,
              ),
            ),
            if (description.length > 120)
              TextButton(
                onPressed: () => setState(() => _expanded = !_expanded),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  _expanded
                      ? (ar ? 'عرض أقل' : 'Show less')
                      : (ar ? 'قراءة المزيد' : 'Read more'),
                  style: TextStyle(
                    color: colors.primary,
                    fontWeight: FontWeight.w600,
                    fontSize: 12.sp,
                  ),
                ),
              ),
          ],
          if (domain.isNotEmpty ||
              term.isNotEmpty ||
              weeks > 0 ||
              hours > 0 ||
              openSeats > 0 ||
              deadline != null ||
              project.commitment.requireExitHandoff) ...[
            SizedBox(height: 12.h),
            Wrap(
              spacing: 7.w,
              runSpacing: 7.h,
              children: [
                if (domain.isNotEmpty)
                  _ProjectFact(icon: Icons.category_outlined, text: domain),
                if (term.isNotEmpty)
                  _ProjectFact(icon: Icons.school_outlined, text: term),
                if (weeks > 0)
                  _ProjectFact(
                    icon: Icons.date_range_outlined,
                    text: ar ? '$weeks أسبوع' : '$weeks weeks',
                  ),
                if (hours > 0)
                  _ProjectFact(
                    icon: Icons.schedule_outlined,
                    text: ar ? '$hours ساعة/أسبوع' : '$hours h/week',
                  ),
                if (openSeats > 0)
                  _ProjectFact(
                    icon: Icons.event_seat_outlined,
                    text: ar
                        ? '$openSeats مقاعد متاحة'
                        : '$openSeats open seats',
                  ),
                if (deadline != null)
                  _ProjectFact(
                    icon: Icons.event_outlined,
                    text: ar
                        ? 'ينتهي ${WorkspaceTokens.formatShortDate(deadline.toLocal())}'
                        : 'Closes ${WorkspaceTokens.formatShortDate(deadline.toLocal())}',
                  ),
                if (project.commitment.requireExitHandoff)
                  _ProjectFact(
                    icon: Icons.swap_horiz_rounded,
                    text: ar ? 'تسليم عند المغادرة' : 'Exit handoff',
                  ),
              ],
            ),
          ],
          if (tech.isNotEmpty) ...[
            SizedBox(height: 13.h),
            Divider(height: 1, color: semantic.divider),
            SizedBox(height: 10.h),
            Text(
              ar ? 'التقنيات المستخدمة' : 'Technology stack',
              style: theme.textTheme.labelLarge?.copyWith(
                color: semantic.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 12.5.sp,
              ),
            ),
            SizedBox(height: 8.h),
            Wrap(
              spacing: 6.w,
              runSpacing: 6.h,
              children: [
                for (final item in tech)
                  _ProjectFact(text: item, tinted: true),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ProjectFact extends StatelessWidget {
  const _ProjectFact({required this.text, this.icon, this.tinted = false});
  final String text;
  final IconData? icon;
  final bool tinted;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final semantic = context.appColors;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 5.h),
      decoration: BoxDecoration(
        color: tinted ? semantic.selectedSurface : semantic.elevatedSurface,
        borderRadius: BorderRadius.circular(10.r),
        border: Border.all(
          color: tinted
              ? colors.primary.withValues(alpha: 0.14)
              : semantic.border,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14.sp, color: colors.primary),
            SizedBox(width: 5.w),
          ],
          Flexible(
            child: Text(
              text,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: tinted ? colors.primary : semantic.textSecondary,
                fontWeight: FontWeight.w600,
                fontSize: 11.sp,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
