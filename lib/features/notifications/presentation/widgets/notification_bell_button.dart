import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/di/injection.dart';
import 'package:t2mna/core/routes/routes_name.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/features/notifications/domain/usecases/notification_usecases.dart';

class NotificationBellButton extends StatefulWidget {
  const NotificationBellButton({super.key, this.onTap, this.iconColor});

  final VoidCallback? onTap;
  final Color? iconColor;

  @override
  State<NotificationBellButton> createState() => _NotificationBellButtonState();
}

class _NotificationBellButtonState extends State<NotificationBellButton> {
  late final Stream<int> _unreadStream;

  @override
  void initState() {
    super.initState();
    _unreadStream = getIt<WatchUnreadNotificationCountUseCase>()();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<int>(
      stream: _unreadStream,
      builder: (context, snapshot) {
        final count = snapshot.data ?? 0;
        final badgeText = count > 99 ? '99+' : '$count';

        return InkWell(
          borderRadius: BorderRadius.circular(14.r),
          onTap:
              widget.onTap ??
              () => Navigator.pushNamed(context, RouteNames.notifications),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Padding(
                padding: EdgeInsets.all(6.w),
                child: Icon(
                  Icons.notifications_none_rounded,
                  size: 24.sp,
                  color:
                      widget.iconColor ??
                      Theme.of(context).iconTheme.color ??
                      AppColors.textColor,
                ),
              ),
              if (count > 0)
                Positioned(
                  right: 2.w,
                  top: 2.h,
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 5.w,
                      vertical: 1.5.h,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryColor,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    constraints: BoxConstraints(
                      minWidth: 16.w,
                      minHeight: 16.w,
                    ),
                    child: Center(
                      child: Text(
                        badgeText,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 9.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
