import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_meeting_model.dart';

/// Refreshes presentation at meeting boundaries and after returning to the app.
class MeetingTimelineBuilder extends StatefulWidget {
  const MeetingTimelineBuilder({
    super.key,
    required this.meetings,
    required this.builder,
    this.clock,
  });

  final List<WorkspaceMeetingModel> meetings;
  final Widget Function(BuildContext context, DateTime now) builder;
  final DateTime Function()? clock;

  @override
  State<MeetingTimelineBuilder> createState() => _MeetingTimelineBuilderState();
}

class _MeetingTimelineBuilderState extends State<MeetingTimelineBuilder>
    with WidgetsBindingObserver {
  Timer? _timer;
  late DateTime _now;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _schedule();
  }

  @override
  void didUpdateWidget(covariant MeetingTimelineBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    _schedule();
  }

  void _schedule() {
    _timer?.cancel();
    _now = widget.clock?.call() ?? DateTime.now();
    DateTime? next;
    for (final meeting in widget.meetings) {
      if (meeting.status == MeetingStatus.cancelled ||
          meeting.status == MeetingStatus.completed) {
        continue;
      }
      for (final boundary in [meeting.scheduledAt, meeting.endsAt]) {
        if (boundary.isAfter(_now) &&
            (next == null || boundary.isBefore(next))) {
          next = boundary;
        }
      }
    }
    if (next != null) {
      final delay = next.difference(_now);
      _timer = Timer(
        delay > const Duration(minutes: 1) ? const Duration(minutes: 1) : delay,
        _refresh,
      );
    }
  }

  void _refresh() {
    if (!mounted) return;
    setState(_schedule);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _now);
}
