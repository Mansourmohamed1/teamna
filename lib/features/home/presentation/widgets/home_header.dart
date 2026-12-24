import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/di/injection.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/features/home/domain/entities/home_summary_entity.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';
import 'package:t2mna/features/notifications/domain/usecases/notification_usecases.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_avatar.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_tokens.dart';

class HomeHeader extends StatefulWidget {
  final String userName;
  final String initials;
  final String? photoUrl;
  final String contextualSubtitle;
  final int attentionCount;
  final VoidCallback? onNotificationTap;
  final VoidCallback? onMessagesTap;

  const HomeHeader({
    super.key,
    required this.userName,
    required this.initials,
    this.photoUrl,
    this.contextualSubtitle = 'You are all caught up.',
    this.attentionCount = 0,
    this.onNotificationTap,
    this.onMessagesTap,
  });

  @override
  State<HomeHeader> createState() => _HomeHeaderState();
}

class _HomeHeaderState extends State<HomeHeader> {
  late final Stream<int> _unreadStream;

  @override
  void initState() {
    super.initState();
    _unreadStream = getIt<WatchUnreadNotificationCountUseCase>()();
  }

  @override
  Widget build(BuildContext context) {
    final userName = widget.userName;
    final initials = widget.initials;
    final photoUrl = widget.photoUrl;
    final contextualSubtitle = widget.contextualSubtitle;
    final attentionCount = widget.attentionCount;
    final onNotificationTap = widget.onNotificationTap;
    final onMessagesTap = widget.onMessagesTap;
    final greeting = HomeSummaryEntity.greetingForHour(DateTime.now().hour);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                HomeAmbientDecoration(size: 66.w, color: AppColors.purple500),
                Container(
                  padding: EdgeInsets.all(2.5.w),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppColors.purple500.withValues(alpha: 0.65),
                        AppColors.orangeColor.withValues(alpha: 0.45),
                      ],
                    ),
                  ),
                  child: WorkspaceAvatar(
                    name: userName,
                    initials: initials,
                    photoUrl: photoUrl,
                    size: 46.w,
                    backgroundColor: AppColors.lightPurpleColor,
                    foregroundColor: AppColors.primaryColor,
                    borderColor: AppColors.whiteColor,
                    borderWidth: 2,
                  ),
                ),
              ],
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          '$greeting · Welcome back',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: WorkspaceTokens.captionStyle(
                            context: context,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                            fontSize: 11.5.sp,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 1.h),
                  Text(
                    userName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyles.headline2.copyWith(
                      fontFamily: AppFonts.Poppins,
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.w700,
                      fontSize: 21.sp,
                      height: 1.18,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: 10.w),
            if (onMessagesTap != null)
              IconButton(
                tooltip: Localizations.localeOf(context).languageCode == 'ar'
                    ? 'الرسائل'
                    : 'Messages',
                onPressed: onMessagesTap,
                icon: const Icon(Icons.forum_outlined),
              ),
            StreamBuilder<int>(
              stream: _unreadStream,
              builder: (context, snapshot) => _NotificationActionButton(
                attentionCount: snapshot.data ?? 0,
                onTap: onNotificationTap,
              ),
            ),
          ],
        ),
        SizedBox(height: 10.h),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 7.h),
          decoration: BoxDecoration(
            color: Theme.of(context).brightness == Brightness.dark
                ? Theme.of(context).colorScheme.surface.withValues(alpha: 0.90)
                : AppColors.whiteColor.withValues(alpha: 0.78),
            borderRadius: BorderRadius.circular(AppSizes.radiusRound),
            border: Border.all(
              color: Theme.of(context).colorScheme.primary.withValues(
                alpha: Theme.of(context).brightness == Brightness.dark
                    ? 0.24
                    : 0.12,
              ),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 7.w,
                height: 7.w,
                decoration: BoxDecoration(
                  color: attentionCount > 0
                      ? AppColors.orangeColor
                      : AppColors.primaryColor,
                  shape: BoxShape.circle,
                ),
              ),
              SizedBox(width: 8.w),
              Flexible(
                child: Text(
                  contextualSubtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: WorkspaceTokens.captionStyle(
                    context: context,
                    color: Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.w500,
                    fontSize: 11.5.sp,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ).animate().fadeIn(duration: 240.ms).slideY(begin: -0.02, end: 0);
  }
}

class _NotificationActionButton extends StatelessWidget {
  const _NotificationActionButton({required this.attentionCount, this.onTap});

  final int attentionCount;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: 'Updates and notifications',
      child: Material(
        color: isDark
            ? colors.surface.withValues(alpha: 0.92)
            : AppColors.whiteColor.withValues(alpha: 0.88),
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Container(
            width: 46.w,
            height: 46.w,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: colors.primary.withValues(alpha: isDark ? 0.26 : 0.14),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryColor.withValues(alpha: 0.08),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(
                  Icons.notifications_none_rounded,
                  color: colors.primary,
                  size: 22.sp,
                ),
                if (attentionCount > 0)
                  PositionedDirectional(
                    top: 9.h,
                    end: 9.w,
                    child: Container(
                      width: 10.w,
                      height: 10.w,
                      padding: EdgeInsets.symmetric(horizontal: 2.w),
                      decoration: BoxDecoration(
                        color: AppColors.orangeColor,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.whiteColor,
                          width: 1.6,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
