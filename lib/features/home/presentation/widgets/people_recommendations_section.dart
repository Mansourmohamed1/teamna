import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/home/domain/entities/home_summary_entity.dart';
import 'package:t2mna/features/home/presentation/widgets/developer_network_card.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';

/// Compact horizontal developer discovery strip integrated into the Home feed.
class PeopleRecommendationsSection extends StatelessWidget {
  const PeopleRecommendationsSection({
    super.key,
    required this.people,
    this.currentUid,
    this.onPersonTap,
    this.onMessage,
    this.onInvite,
    this.onViewAllTap,
  });

  final List<HomePersonRecommendation> people;
  final String? currentUid;
  final ValueChanged<HomePersonRecommendation>? onPersonTap;
  final ValueChanged<HomePersonRecommendation>? onMessage;
  final ValueChanged<HomePersonRecommendation>? onInvite;
  final VoidCallback? onViewAllTap;

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final cardWidth = (MediaQuery.sizeOf(context).width * 0.74).clamp(
      248.0,
      308.0,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HomeSectionHeader(
          eyebrow: ar ? 'المجتمع' : 'Community',
          title: ar ? 'مطورون للتعاون' : 'People You Should Meet',
          subtitle: ar
              ? 'تعرّف على مجتمع المطورين'
              : 'Meet developers in your community.',
          count: people.isNotEmpty ? people.length : null,
          actionLabel: onViewAllTap == null
              ? null
              : (ar ? 'عرض الكل' : 'View All'),
          onActionTap: onViewAllTap,
        ),
        SizedBox(height: 12.h),
        if (people.isEmpty)
          HomeGlassSurface(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
            child: Row(
              children: [
                Container(
                  width: 38.w,
                  height: 38.w,
                  decoration: BoxDecoration(
                    color: context.appColors.selectedSurface,
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Icon(
                    Icons.people_outline_rounded,
                    size: 20.sp,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Text(
                    ar
                        ? 'ستظهر توصيات المجتمع عند توفرها.'
                        : 'Community recommendations will appear here.',
                    style: TextStyle(
                      color: context.appColors.textSecondary,
                      fontSize: 12.5.sp,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            clipBehavior: Clip.none,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < people.length; i++) ...[
                    SizedBox(
                      width: cardWidth,
                      child: DeveloperNetworkCard(
                        person: people[i],
                        compact: true,
                        onProfile: () => onPersonTap?.call(people[i]),
                        onMessage:
                            onMessage == null ||
                                currentUid == null ||
                                people[i].userId == currentUid ||
                                people[i].userId.isEmpty
                            ? null
                            : () => onMessage!(people[i]),
                        onInvite:
                            onInvite == null ||
                                currentUid == null ||
                                people[i].userId == currentUid ||
                                people[i].userId.isEmpty
                            ? null
                            : () => onInvite!(people[i]),
                      ),
                    ),
                    if (i < people.length - 1) SizedBox(width: 12.w),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}
