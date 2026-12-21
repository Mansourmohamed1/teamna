import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/services/external_link_service.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/utils/app_toast.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_meeting_model.dart';
import 'package:toastification/toastification.dart';

class MeetingDetailsScreen extends StatelessWidget {
  const MeetingDetailsScreen({super.key, required this.meeting});

  final WorkspaceMeetingModel meeting;

  @override
  Widget build(BuildContext context) {
    final date = meeting.scheduledAt.toLocal();
    final dateLabel = MaterialLocalizations.of(context).formatFullDate(date);
    final timeLabel = MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(date),
    );
    final hasLink = meeting.isJoinable;

    return Scaffold(
      appBar: AppBar(title: const Text('Meeting details')),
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
                const Icon(Icons.video_camera_front_rounded,
                    color: Colors.white, size: 30),
                SizedBox(height: 16.h),
                Text(meeting.title,
                    style: TextStyle(color: Colors.white, fontSize: 21.sp,
                        fontWeight: FontWeight.w800)),
                SizedBox(height: 8.h),
                Text('$dateLabel · $timeLabel',
                    style: TextStyle(color: Colors.white.withValues(alpha: .88),
                        fontSize: 13.sp)),
                SizedBox(height: 14.h),
                _StatusPill(status: meeting.status.name),
              ],
            ),
          ),
          SizedBox(height: 16.h),
          _DetailTile(icon: Icons.schedule_rounded, title: 'Duration',
              value: '${meeting.durationMinutes} minutes'),
          _DetailTile(icon: Icons.people_alt_outlined, title: 'Participants',
              value: '${meeting.participantIds.length} team members'),
          _DetailTile(icon: Icons.person_outline_rounded, title: 'Organizer',
              value: meeting.organizerName.isEmpty ? meeting.organizerId : meeting.organizerName),
          if (meeting.agenda.trim().isNotEmpty)
            _DetailTile(icon: Icons.notes_rounded, title: 'Agenda', value: meeting.agenda),
          SizedBox(height: 12.h),
          Container(
            padding: EdgeInsets.all(16.w),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(18.r),
              border: Border.all(color: Theme.of(context).dividerColor.withValues(alpha: .5)),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Google Meet', style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w800)),
              SizedBox(height: 8.h),
              if (hasLink) ...[
                SelectableText(meeting.meetingUrl,
                    style: TextStyle(color: AppColors.primaryColor, fontSize: 13.sp)),
                SizedBox(height: 12.h),
                Row(children: [
                  Expanded(child: FilledButton.icon(
                    onPressed: () => ExternalLinkService.openWithFeedback(context, meeting.meetingUrl),
                    icon: const Icon(Icons.video_call_rounded), label: const Text('Join meeting'),
                  )),
                  SizedBox(width: 8.w),
                  IconButton.filledTonal(
                    tooltip: 'Copy link',
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: meeting.meetingUrl));
                      if (!context.mounted) return;
                      AppToast.showToast(context: context, title: 'Meeting link',
                          description: 'Link copied.', type: ToastificationType.success);
                    },
                    icon: const Icon(Icons.copy_rounded),
                  ),
                ]),
              ] else
                Text(
                  meeting.status == MeetingStatus.cancelled
                      ? 'This meeting has been cancelled.'
                      : 'The Meet link is not available yet. Check the meeting sync status and retry from Meeting Room.',
                  style: TextStyle(color: Theme.of(context).hintColor, fontSize: 13.sp),
                ),
              if (meeting.calendarSyncStatus != null) ...[
                SizedBox(height: 8.h),
                Text('Sync status: ${meeting.calendarSyncStatus}',
                    style: TextStyle(fontSize: 11.sp, color: Theme.of(context).hintColor)),
              ],
            ]),
          ),
        ],
      ),
    );
  }
}

class _DetailTile extends StatelessWidget {
  const _DetailTile({required this.icon, required this.title, required this.value});
  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) => Card(
    elevation: 0,
    margin: EdgeInsets.only(bottom: 8.h),
    child: ListTile(
      leading: Icon(icon, color: AppColors.primaryColor),
      title: Text(title, style: TextStyle(fontSize: 11.sp, color: Theme.of(context).hintColor)),
      subtitle: Text(value, style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w600)),
    ),
  );
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status});
  final String status;
  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
    decoration: BoxDecoration(color: Colors.white.withValues(alpha: .18), borderRadius: BorderRadius.circular(30.r)),
    child: Text(status.toUpperCase(), style: TextStyle(color: Colors.white, fontSize: 10.sp, fontWeight: FontWeight.w800)),
  );
}
