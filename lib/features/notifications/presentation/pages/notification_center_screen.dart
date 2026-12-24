import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/di/injection.dart';
import 'package:t2mna/core/shared/widgets/main_app_bar.dart';
import 'package:t2mna/core/shared/widgets/project_shared_components.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';
import 'package:t2mna/features/notifications/domain/entities/app_notification_entity.dart';
import 'package:t2mna/features/notifications/presentation/cubit/notification_cubit.dart';
import 'package:t2mna/features/notifications/presentation/cubit/notification_state.dart';
import 'package:t2mna/features/notifications/presentation/routing/notification_navigation_handler.dart';

class NotificationCenterScreen extends StatefulWidget {
  const NotificationCenterScreen({
    super.key,
    this.cubit,
    this.navigationHandler,
  });

  final NotificationCubit? cubit;
  final NotificationNavigationHandler? navigationHandler;

  @override
  State<NotificationCenterScreen> createState() =>
      _NotificationCenterScreenState();
}

class _NotificationCenterScreenState extends State<NotificationCenterScreen> {
  late final NotificationCubit _cubit;
  late final bool _ownsCubit;

  @override
  void initState() {
    super.initState();
    _ownsCubit = widget.cubit == null;
    _cubit = widget.cubit ?? getIt<NotificationCubit>();
    _cubit.startWatching();
  }

  @override
  void dispose() {
    if (_ownsCubit) {
      _cubit.close();
    }
    super.dispose();
  }

  String _relativeTime(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${time.day}/${time.month}/${time.year}';
  }

  IconData _iconForType(NotificationType type) {
    switch (type) {
      case NotificationType.applicationCreated:
      case NotificationType.applicationReceived:
      case NotificationType.applicationAccepted:
      case NotificationType.applicationRejected:
        return Icons.assignment_ind_outlined;
      case NotificationType.memberAdded:
      case NotificationType.memberJoined:
      case NotificationType.memberRoleChanged:
      case NotificationType.memberRemoved:
        return Icons.groups_outlined;
      case NotificationType.taskCreated:
      case NotificationType.taskAssigned:
      case NotificationType.taskStatusChanged:
      case NotificationType.taskCompleted:
      case NotificationType.taskBlocked:
      case NotificationType.taskUpdated:
      case NotificationType.taskComment:
      case NotificationType.taskCommentCreated:
        return Icons.task_alt_rounded;
      case NotificationType.handoffCreated:
      case NotificationType.handoffReceived:
      case NotificationType.handoffUpdated:
        return Icons.swap_horiz_rounded;
      default:
        return Icons.notifications_none_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return BlocProvider.value(
      value: _cubit,
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        extendBodyBehindAppBar: true,
        appBar: const MainAppBar(title: 'Notifications', showAction: false),
        body: TeamnaHomeBackground(
          child: MainAppBarContent(
            child: BlocBuilder<NotificationCubit, NotificationState>(
              builder: (context, state) {
                if (state is NotificationInitial ||
                    state is NotificationLoading) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (state is NotificationError) {
                  return Center(
                    child: Padding(
                      padding: EdgeInsets.all(
                        AppSizes.screenHorizontalPadding.w,
                      ),
                      child: ProjectErrorState(
                        title: 'Could Not Load Notifications',
                        message: state.message,
                        onRetry: _cubit.startWatching,
                      ),
                    ),
                  );
                }
                final loaded = state as NotificationLoaded;
                final items = loaded.filteredNotifications;

                return Column(
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        AppSizes.screenHorizontalPadding.w,
                        8.h,
                        AppSizes.screenHorizontalPadding.w,
                        8.h,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              loaded.unreadCount > 0
                                  ? '${loaded.unreadCount} unread'
                                  : 'All caught up',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyles.caption.copyWith(
                                fontFamily: AppFonts.Poppins,
                                color: AppColors.primaryColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (loaded.unreadCount > 0)
                            TextButton(
                              onPressed: loaded.isMarkingAll
                                  ? null
                                  : _cubit.markAllAsRead,
                              child: Text(
                                loaded.isMarkingAll
                                    ? 'Marking...'
                                    : 'Mark all as read',
                                style: TextStyles.caption.copyWith(
                                  fontFamily: AppFonts.Poppins,
                                  color: AppColors.primaryColor,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    SizedBox(
                      height: 36.h,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: EdgeInsets.symmetric(
                          horizontal: AppSizes.screenHorizontalPadding.w,
                        ),
                        children: NotificationCategory.values.map((cat) {
                          final selected = loaded.selectedFilter == cat;
                          final label = switch (cat) {
                            NotificationCategory.all => 'All',
                            NotificationCategory.unread => 'Unread',
                            NotificationCategory.archived => 'Archived',
                            NotificationCategory.projects => 'Projects',
                            NotificationCategory.tasks => 'Tasks',
                            NotificationCategory.team => 'Team',
                          };
                          return Padding(
                            padding: EdgeInsets.only(right: 8.w),
                            child: ChoiceChip(
                              label: Text(label),
                              selected: selected,
                              onSelected: (_) => _cubit.selectFilter(cat),
                              selectedColor: AppColors.primaryColor,
                              labelStyle: TextStyles.caption2.copyWith(
                                fontFamily: AppFonts.Poppins,
                                color: selected
                                    ? Colors.white
                                    : theme.textTheme.bodyMedium?.color,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    SizedBox(height: 8.h),
                    Expanded(
                      child: items.isEmpty
                          ? Center(
                              child: Padding(
                                padding: EdgeInsets.all(
                                  AppSizes.screenHorizontalPadding.w,
                                ),
                                child: const ProjectEmptyState(
                                  icon: Icons.notifications_off_outlined,
                                  title: 'No notifications yet',
                                  subtitle: 'Updates about your projects, tasks, and applications will appear here.',
                                ),
                              ),
                            )
                          : ListView.separated(
                              padding: EdgeInsets.fromLTRB(
                                AppSizes.screenHorizontalPadding.w,
                                4.h,
                                AppSizes.screenHorizontalPadding.w,
                                24.h,
                              ),
                              itemCount:
                                  items.length + (loaded.hasMore ? 1 : 0),
                              separatorBuilder: (_, _) =>
                                  SizedBox(height: 10.h),
                              itemBuilder: (context, index) {
                                if (index >= items.length) {
                                  return Center(
                                    child: TextButton(
                                      onPressed: _cubit.loadMore,
                                      child: const Text('Load more'),
                                    ),
                                  );
                                }
                                final item = items[index];
                                return Dismissible(
                                  key: ValueKey('notif_${item.id}'),
                                  background: Container(
                                    alignment: AlignmentDirectional.centerStart,
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 18.w,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.primaryColor,
                                      borderRadius: BorderRadius.circular(14.r),
                                    ),
                                    child: Icon(
                                      item.isArchived
                                          ? Icons.unarchive_outlined
                                          : Icons.archive_outlined,
                                      color: Colors.white,
                                    ),
                                  ),
                                  secondaryBackground: Container(
                                    alignment: AlignmentDirectional.centerEnd,
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 18.w,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.red.shade600,
                                      borderRadius: BorderRadius.circular(14.r),
                                    ),
                                    child: const Icon(
                                      Icons.delete_outline_rounded,
                                      color: Colors.white,
                                    ),
                                  ),
                                  onDismissed: (direction) async {
                                    final messenger = ScaffoldMessenger.of(
                                      context,
                                    );
                                    messenger.hideCurrentSnackBar();
                                    if (direction ==
                                        DismissDirection.startToEnd) {
                                      if (item.isArchived) {
                                        await _cubit.unarchiveNotification(
                                          item.id,
                                        );
                                      } else {
                                        await _cubit.archiveNotification(
                                          item.id,
                                        );
                                        messenger.showSnackBar(
                                          SnackBar(
                                            content: const Text(
                                              'Notification archived',
                                            ),
                                            action: SnackBarAction(
                                              label: 'Undo',
                                              onPressed: () =>
                                                  _cubit.unarchiveNotification(
                                                    item.id,
                                                  ),
                                            ),
                                          ),
                                        );
                                      }
                                    } else {
                                      await _cubit.deleteNotification(item.id);
                                      messenger.showSnackBar(
                                        SnackBar(
                                          content: const Text(
                                            'Notification deleted',
                                          ),
                                          action: SnackBarAction(
                                            label: 'Undo',
                                            onPressed: () => _cubit
                                                .restoreNotification(item.id),
                                          ),
                                        ),
                                      );
                                    }
                                  },
                                  child: _NotificationTile(
                                    notification: item,
                                    icon: _iconForType(item.type),
                                    timeLabel: _relativeTime(item.createdAt),
                                    onTap: () async {
                                      if (!item.isRead) {
                                        await _cubit.markAsRead(item.id);
                                      }
                                      if (widget.navigationHandler != null) {
                                        await widget.navigationHandler!
                                            .handleNotificationTap(item);
                                      } else if (getIt
                                          .isRegistered<
                                            NotificationNavigationHandler
                                          >()) {
                                        await getIt<
                                              NotificationNavigationHandler
                                            >()
                                            .handleNotificationTap(item);
                                      }
                                    },
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({
    required this.notification,
    required this.icon,
    required this.timeLabel,
    required this.onTap,
  });

  final AppNotificationEntity notification;
  final IconData icon;
  final String timeLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final unread = !notification.isRead;
    return Material(
      color: unread
          ? AppColors.primaryColor.withValues(alpha: 0.08)
          : theme.cardColor,
      borderRadius: BorderRadius.circular(16.r),
      child: InkWell(
        borderRadius: BorderRadius.circular(16.r),
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.all(14.w),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(
              color: unread
                  ? AppColors.primaryColor.withValues(alpha: 0.25)
                  : AppColors.bordercl,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 20.r,
                backgroundColor: AppColors.primaryColor.withValues(alpha: 0.14),
                child: Icon(icon, color: AppColors.primaryColor, size: 20.sp),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            notification.title,
                            style: TextStyles.subtitle.copyWith(
                              fontFamily: AppFonts.Poppins,
                              fontSize: 13.5.sp,
                              fontWeight: unread
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                            ),
                          ),
                        ),
                        if (unread)
                          Container(
                            width: 8.w,
                            height: 8.w,
                            decoration: const BoxDecoration(
                              color: AppColors.primaryColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    if (notification.body.isNotEmpty) ...[
                      SizedBox(height: 4.h),
                      Text(
                        notification.body,
                        style: TextStyles.caption.copyWith(
                          fontFamily: AppFonts.Poppins,
                          height: 1.35,
                        ),
                      ),
                    ],
                    SizedBox(height: 6.h),
                    Text(
                      timeLabel,
                      style: TextStyles.caption2.copyWith(
                        fontFamily: AppFonts.Poppins,
                        color: AppColors.lightPrimaryColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
