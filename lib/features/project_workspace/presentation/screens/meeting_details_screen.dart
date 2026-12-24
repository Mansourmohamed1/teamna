import 'package:flutter/material.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/services/external_link_service.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/utils/app_toast.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_meeting_model.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/meeting_timeline_builder.dart';
import 'package:toastification/toastification.dart';

class MeetingDetailsScreen extends StatelessWidget {
  const MeetingDetailsScreen({super.key, required this.meeting});

  final WorkspaceMeetingModel meeting;

  @override
  Widget build(BuildContext context) => MeetingTimelineBuilder(
    meetings: [meeting],
    builder: (context, now) => _buildAt(context, now),
  );

  Widget _buildAt(BuildContext context, DateTime now) {
    final date = meeting.scheduledAt.toLocal();
    final end = meeting.endsAt.toLocal();
    final dateLabel = MaterialLocalizations.of(context).formatFullDate(date);
    final endDateLabel = MaterialLocalizations.of(context).formatFullDate(end);
    final timeOfDayFormatter = MaterialLocalizations.of(context)
        .formatTimeOfDay(TimeOfDay.fromDateTime(date));
    final endTimeLabel = MaterialLocalizations.of(context)
        .formatTimeOfDay(TimeOfDay.fromDateTime(end));
    final scheduleLabel =
        date.year == end.year && date.month == end.month && date.day == end.day
        ? '$dateLabel · $timeOfDayFormatter – $endTimeLabel (${date.timeZoneName})'
        : '$dateLabel $timeOfDayFormatter – $endDateLabel $endTimeLabel (${date.timeZoneName})';
    final phase = meeting.phaseAt(now);
    final hasLink = meeting.canJoinAt(now);
    final ar = Localizations.localeOf(context).languageCode == 'ar';

    return TeamnaHomeBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          title: Text(ar ? 'تفاصيل الاجتماع' : 'Meeting details'),
        ),
        body: ListView(
        padding: EdgeInsets.all(18.w),
        children: [
          Container(
            padding: EdgeInsets.all(18.w),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22.r),
              gradient: const LinearGradient(
                colors: [Color(0xFF34246D), Color(0xFF6550B5)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.video_camera_front_rounded,
                  color: Colors.white,
                  size: 30,
                ),
                SizedBox(height: 16.h),
                Text(
                  meeting.title,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 21.sp,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 8.h),
                Text(
                  scheduleLabel,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: .88),
                    fontSize: 13.sp,
                  ),
                ),
                SizedBox(height: 14.h),
                _StatusPill(
                  status: switch (phase) {
                    MeetingPhase.upcoming => ar ? 'قادمة' : 'Upcoming',
                    MeetingPhase.live => ar ? 'جارية' : 'Live',
                    MeetingPhase.ended => ar ? 'انتهى الاجتماع' : 'Ended',
                    MeetingPhase.cancelled => ar ? 'ملغاة' : 'Cancelled',
                  },
                ),
              ],
            ),
          ),
          SizedBox(height: 16.h),
          _DetailTile(
            icon: Icons.schedule_rounded,
            title: ar ? 'المدة' : 'Duration',
            value: ar
                ? '${meeting.durationMinutes} دقيقة'
                : '${meeting.durationMinutes} minutes',
          ),
          _DetailTile(
            icon: Icons.people_alt_outlined,
            title: ar ? 'المشاركون' : 'Participants',
            value: ar
                ? '${meeting.participantIds.length} من أعضاء الفريق'
                : '${meeting.participantIds.length} team members',
          ),
          _DetailTile(
            icon: Icons.person_outline_rounded,
            title: ar ? 'المنظم' : 'Organizer',
            value: meeting.organizerName.isEmpty
                ? meeting.organizerId
                : meeting.organizerName,
          ),
          if (meeting.agenda.trim().isNotEmpty)
            _DetailTile(
              icon: Icons.notes_rounded,
              title: ar ? 'جدول الأعمال' : 'Agenda',
              value: meeting.agenda,
            ),
          SizedBox(height: 12.h),
          Container(
            padding: EdgeInsets.all(16.w),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(18.r),
              border: Border.all(
                color: Theme.of(context).dividerColor.withValues(alpha: .5),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Google Meet',
                  style: TextStyle(
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 8.h),
                if (hasLink) ...[
                  SelectableText(
                    meeting.meetingUrl,
                    style: TextStyle(
                      color: AppColors.primaryColor,
                      fontSize: 13.sp,
                    ),
                  ),
                  SizedBox(height: 12.h),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () {
                            if (meeting.isJoinable) {
                              ExternalLinkService.openWithFeedback(
                                context,
                                meeting.meetingUrl,
                              );
                            }
                          },
                          icon: const Icon(Icons.video_call_rounded),
                          label: Text(
                            ar ? 'الانضمام للاجتماع' : 'Join meeting',
                          ),
                        ),
                      ),
                      SizedBox(width: 8.w),
                      IconButton.filledTonal(
                        tooltip: ar ? 'نسخ الرابط' : 'Copy link',
                        onPressed: () async {
                          if (!meeting.isJoinable) return;
                          try {
                            await Clipboard.setData(
                              ClipboardData(text: meeting.meetingUrl.trim()),
                            );
                            if (!context.mounted) return;
                            AppToast.showToast(
                              context: context,
                              title: ar ? 'رابط الاجتماع' : 'Meeting link',
                              description: ar
                                  ? 'تم نسخ الرابط.'
                                  : 'Link copied.',
                              type: ToastificationType.success,
                            );
                          } catch (_) {
                            if (!context.mounted) return;
                            AppToast.showToast(
                              context: context,
                              title: ar
                                  ? 'تعذر نسخ الرابط'
                                  : 'Could not copy link',
                              description: ar
                                  ? 'حاول مرة أخرى.'
                                  : 'Please try again.',
                              type: ToastificationType.error,
                            );
                          }
                        },
                        icon: const Icon(Icons.copy_rounded),
                      ),
                    ],
                  ),
                ] else
                  Text(
                    switch (phase) {
                      MeetingPhase.cancelled =>
                        ar
                            ? 'تم إلغاء الاجتماع.'
                            : 'This meeting has been cancelled.',
                      MeetingPhase.ended => ar ? 'انتهى هذا الاجتماع بالفعل.' : 'Meeting ended. This meeting has already finished.',
                      MeetingPhase.upcoming =>
                        ar ? 'يتاح الرابط عند بدء الاجتماع.' : 'The link becomes available when the meeting starts.',
                      MeetingPhase.live =>
                        ar ? 'رابط الاجتماع غير متاح حالياً.' : 'The Meet link is not available yet. Check the meeting sync status and retry from Meeting Room.',
                    },
                    style: TextStyle(
                      color: Theme.of(context).hintColor,
                      fontSize: 13.sp,
                    ),
                  ),
                if (meeting.calendarSyncStatus != null) ...[
                  SizedBox(height: 8.h),
                  Text(
                    'Sync status: ${meeting.calendarSyncStatus}',
                    style: TextStyle(
                      fontSize: 11.sp,
                      color: Theme.of(context).hintColor,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
      )
    );
  }
}

class _DetailTile extends StatelessWidget {
  const _DetailTile({
    required this.icon,
    required this.title,
    required this.value,
  });
  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) => Card(
    elevation: 0,
    margin: EdgeInsets.only(bottom: 8.h),
    child: ListTile(
      leading: Icon(icon, color: AppColors.primaryColor),
      title: Text(
        title,
        style: TextStyle(fontSize: 11.sp, color: Theme.of(context).hintColor),
      ),
      subtitle: Text(
        value,
        style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w600),
      ),
    ),
  );
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status});
  final String status;
  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .18),
      borderRadius: BorderRadius.circular(30.r),
    ),
    child: Text(
      status.toUpperCase(),
      style: TextStyle(
        color: Colors.white,
        fontSize: 10.sp,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}
