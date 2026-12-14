import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/home/domain/entities/home_summary_entity.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';

class PeopleRecommendationsSection extends StatelessWidget {
  const PeopleRecommendationsSection({
    super.key,
    required this.people,
    this.onPersonTap,
    this.onViewAllTap,
  });
  final List<HomePersonRecommendation> people;
  final ValueChanged<HomePersonRecommendation>? onPersonTap;
  final VoidCallback? onViewAllTap;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      HomeSectionHeader(
        title: 'People You Should Meet',
        subtitle: 'Discover talented people to build something together.',
        actionLabel: onViewAllTap != null ? 'View All' : null,
        onActionTap: onViewAllTap,
      ),
      SizedBox(height: 12.h),
      if (people.isEmpty)
        HomeGlassSurface(
          child: Row(
            children: [
              Icon(
                Icons.people_outline_rounded,
                color: AppColors.primaryColor,
                size: 26.sp,
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Text(
                  'New community recommendations will appear here as public profiles become available.',
                  style: TextStyles.caption2.copyWith(
                    fontFamily: AppFonts.Poppins,
                    color: context.appColors.textPrimary,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        )
      else
        SizedBox(
          height: 248.h,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: people.length,
            padding: EdgeInsets.zero,
            separatorBuilder: (_, __) => SizedBox(width: 13.w),
            itemBuilder: (context, i) => _PersonCard(
              person: people[i],
              onTap: onPersonTap == null ? null : () => onPersonTap!(people[i]),
              width: (MediaQuery.sizeOf(context).width * .79).clamp(
                248.0,
                308.0,
              ),
            ),
          ),
        ),
    ],
  );
}

class _PersonCard extends StatelessWidget {
  const _PersonCard({required this.person, required this.width, this.onTap});
  final HomePersonRecommendation person;
  final double width;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: HomeGlassSurface(
      onTap: onTap,
      radius: 22.r,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.vertical(top: Radius.circular(21.r)),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.primaryColor, AppColors.purple500],
              ),
            ),
            child: Row(
              children: [
                _Avatar(person: person),
                SizedBox(width: 10.w),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        person.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyles.caption.copyWith(
                          fontFamily: AppFonts.Poppins,
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (person.primaryRole.isNotEmpty)
                        Text(
                          person.primaryRole,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyles.caption2.copyWith(
                            fontFamily: AppFonts.Poppins,
                            color: Colors.white.withValues(alpha: .84),
                            fontSize: 10.5.sp,
                          ),
                        ),
                    ],
                  ),
                ),
                if (person.experienceLevel.isNotEmpty)
                  Icon(
                    Icons.workspace_premium_outlined,
                    color: const Color(0xFFFFD385),
                    size: 18.sp,
                  ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(14.w, 11.h, 14.w, 12.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (person.reason.isNotEmpty)
                    _MatchLine(reason: person.reason),
                  SizedBox(height: person.reason.isNotEmpty ? 7.h : 2.h),
                  Text(
                    person.effectiveBio,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyles.caption2.copyWith(
                      fontFamily: AppFonts.Poppins,
                      color: context.appColors.textPrimary,
                      height: 1.3,
                      fontSize: 10.5.sp,
                    ),
                  ),
                  SizedBox(height: 8.h),
                  if (person.skills.isNotEmpty)
                    Wrap(
                      spacing: 5.w,
                      runSpacing: 4.h,
                      children: person.skills
                          .take(3)
                          .map((skill) => _SkillChip(label: skill))
                          .toList(),
                    ),
                  if (onTap != null) ...[
                    SizedBox(height: 8.h),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            'View profile',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyles.caption2.copyWith(
                              fontFamily: AppFonts.Poppins,
                              color: AppColors.primaryColor,
                              fontWeight: FontWeight.w700,
                              fontSize: 10.5.sp,
                            ),
                          ),
                        ),
                        SizedBox(width: 4.w),
                        Icon(
                          Icons.arrow_forward_rounded,
                          size: 14.sp,
                          color: AppColors.primaryColor,
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _MatchLine extends StatelessWidget {
  const _MatchLine({required this.reason});
  final String reason;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(
        Icons.auto_awesome_rounded,
        size: 13.sp,
        color: AppColors.orangeColor,
      ),
      SizedBox(width: 5.w),
      Expanded(
        child: Text(
          reason,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyles.caption2.copyWith(
            fontFamily: AppFonts.Poppins,
            color: context.appColors.textSecondary,
            fontSize: 10.sp,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ],
  );
}

class _SkillChip extends StatelessWidget {
  const _SkillChip({required this.label});
  final String label;
  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(horizontal: 7.w, vertical: 3.h),
    decoration: BoxDecoration(
      color: context.appColors.selectedSurface,
      borderRadius: BorderRadius.circular(20.r),
    ),
    child: Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyles.caption2.copyWith(
        fontFamily: AppFonts.Poppins,
        color: Theme.of(context).brightness == Brightness.dark
            ? context.appColors.selected
            : AppColors.primaryColor,
        fontSize: 9.5.sp,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.person});
  final HomePersonRecommendation person;
  @override
  Widget build(BuildContext context) => Container(
    width: 44.w,
    height: 44.w,
    clipBehavior: Clip.antiAlias,
    decoration: const BoxDecoration(
      shape: BoxShape.circle,
      color: Colors.white,
    ),
    alignment: Alignment.center,
    child: person.photoUrl == null
        ? Text(
            person.initials,
            style: TextStyles.caption.copyWith(
              fontFamily: AppFonts.Poppins,
              color: AppColors.primaryColor,
              fontWeight: FontWeight.w700,
            ),
          )
        : CachedNetworkImage(
            imageUrl: person.photoUrl!,
            fit: BoxFit.cover,
            errorWidget: (_, _, _) => Text(
              person.initials,
              style: TextStyles.caption.copyWith(
                fontFamily: AppFonts.Poppins,
                color: AppColors.primaryColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
  );
}
