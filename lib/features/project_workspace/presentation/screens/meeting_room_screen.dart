import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:toastification/toastification.dart';
import 'package:t2mna/core/constants/app_design.dart';
import 'package:t2mna/core/services/external_link_service.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/utils/app_toast.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_meeting_model.dart';
import 'package:t2mna/features/project_workspace/data/models/pending_meeting_creation.dart';
import 'package:t2mna/features/project_workspace/domain/workspace_permission_policy.dart';
import 'package:t2mna/features/project_workspace/presentation/cubit/meeting_room_cubit.dart';
import 'package:t2mna/features/project_workspace/presentation/screens/meeting_details_screen.dart';
import 'package:t2mna/features/project_workspace/presentation/utils/meeting_date_time.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/meeting_timeline_builder.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_ui.dart';

class MeetingRoomScreen extends StatefulWidget {
  const MeetingRoomScreen({
    super.key,
    required this.projectId,
    required this.actorId,
    this.isPrimaryLeader = false,
    this.canCreateMeetings = false,
    this.canManageMeetings = false,
  });

  final String projectId;
  final String actorId;
  final bool isPrimaryLeader;
  final bool canCreateMeetings;
  final bool canManageMeetings;

  @override
  State<MeetingRoomScreen> createState() => _MeetingRoomScreenState();
}

class _MeetingRoomScreenState extends State<MeetingRoomScreen>
    with WidgetsBindingObserver {
  void _openMeetingDetails(
    BuildContext context,
    WorkspaceMeetingModel meeting,
  ) {
    final cubit = context.read<MeetingRoomCubit>();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: BlocBuilder<MeetingRoomCubit, MeetingRoomState>(
            builder: (context, state) {
              if (state.loading) {
                return const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
              }
              final matches = state.meetings.where(
                (item) => item.id == meeting.id,
              );
              if (state.watchError != null || matches.isEmpty) {
                return Scaffold(
                  appBar: AppBar(title: const Text('Meeting details')),
                  body: Center(
                    child: Text(
                      state.watchError != null
                          ? 'Unable to refresh meeting details. Return to Meeting Room and retry.'
                          : 'This meeting is no longer available.',
                    ),
                  ),
                );
              }
              return MeetingDetailsScreen(meeting: matches.first);
            },
          ),
        ),
      ),
    );
  }

  bool _refreshingConnection = false;
  bool _googleOnboardingDismissed = false;
  List<PendingMeetingCreation> _pendingRecoveries = const [];
  String? _recoveringMeetingId;

  String get projectId => widget.projectId;
  String get actorId => widget.actorId;
  bool get isPrimaryLeader => widget.isPrimaryLeader;
  bool get canCreateMeetings => isPrimaryLeader || widget.canCreateMeetings;
  bool get canManageMeetings => isPrimaryLeader || widget.canManageMeetings;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadOnboardingPreference();
    _loadPendingRecoveries();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted)
        context.read<MeetingRoomCubit>().loadGoogleConnectionStatus();
    });
  }

  @override
  void didUpdateWidget(covariant MeetingRoomScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.projectId != widget.projectId ||
        oldWidget.actorId != widget.actorId) {
      _loadPendingRecoveries();
      _loadOnboardingPreference();
    }
  }

  Future<void> _loadOnboardingPreference() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _googleOnboardingDismissed =
          prefs.getBool('meeting_google_onboarding_${widget.actorId}') ?? false;
    });
  }

  Future<void> _loadPendingRecoveries() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      final pending = PendingMeetingCreationStore(prefs)
          .readAll(widget.projectId, widget.actorId);
      setState(() => _pendingRecoveries = pending);
    } catch (_) {
      // Recovery UI is best-effort; the main Meeting Room must remain usable.
    }
  }

  Future<void> _recoverPendingMeeting(
    BuildContext context,
    PendingMeetingCreation operation,
  ) async {
    if (_recoveringMeetingId != null) return;
    setState(() => _recoveringMeetingId = operation.meetingId);
    final cubit = context.read<MeetingRoomCubit>();
    final ok = await cubit.createMeetingWithGoogleMeet(
      projectId: projectId,
      meetingId: operation.meetingId,
      actorId: actorId,
      title: operation.title,
      agenda: operation.agenda,
      scheduledAtUtc: operation.scheduledAtUtc,
      durationMinutes: operation.durationMinutes,
      participantIds: operation.participantIds,
    );
    if (!mounted) return;

    if (ok) {
      try {
        final prefs = await SharedPreferences.getInstance();
        await PendingMeetingCreationStore(prefs)
            .clear(projectId, actorId, operation.meetingId);
      } catch (_) {
        // A stale local recovery entry is harmless: new forms never reuse it.
      }
    }
    if (!mounted) return;
    setState(() {
      _recoveringMeetingId = null;
      if (ok) {
        _pendingRecoveries = _pendingRecoveries
            .where((item) => item.meetingId != operation.meetingId)
            .toList(growable: false);
      }
    });
  }

  Future<void> _dismissGoogleOnboarding() async {
    setState(() => _googleOnboardingDismissed = true);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('meeting_google_onboarding_${widget.actorId}', true);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshConnectionStatus();
    }
  }

  Future<void> _refreshConnectionStatus() async {
    if (_refreshingConnection || !mounted) return;
    _refreshingConnection = true;
    try {
      await context.read<MeetingRoomCubit>().loadGoogleConnectionStatus();
    } finally {
      _refreshingConnection = false;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TeamnaHomeBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          title: const Text('Meeting Room'),
        ),
      // Meeting creation is granted by the project owner through the stored
      // co-leader permission. Firestore enforces the same permission.
      floatingActionButton: !canCreateMeetings
          ? null
          : BlocBuilder<MeetingRoomCubit, MeetingRoomState>(
              builder: (context, state) => FloatingActionButton.extended(
                onPressed:
                    state.googleConnected &&
                        !state.submitting &&
                        canCreateMeetings
                    ? () => _showCreateMeetingSheet(context)
                    : null,
                icon: const Icon(Icons.video_call_outlined),
                label: const Text('Schedule'),
              ),
            ),
      body: BlocConsumer<MeetingRoomCubit, MeetingRoomState>(
        listener: (context, state) {
          if (state.error != null && state.meetings.isEmpty) {
            return;
          }
          final msg = state.error ?? state.successMessage;
          if (msg != null) {
            AppToast.showToast(
              context: context,
              title: state.error != null ? 'Meeting error' : 'Meeting Room',
              description: msg,
              type: state.error != null
                  ? ToastificationType.error
                  : ToastificationType.success,
            );
            context.read<MeetingRoomCubit>().clearFeedback();
          }
        },
        builder: (context, state) => MeetingTimelineBuilder(
          meetings: state.meetings,
          builder: (context, now) {
            Widget content;
            if (state.loading) {
              content = const Center(child: CircularProgressIndicator());
            } else if (state.error != null && state.meetings.isEmpty) {
              debugPrint('MeetingRoomScreen: error state: ${state.error}');
              content = SingleChildScrollView(
                padding: EdgeInsets.all(AppDesign.padding),
                child: WorkspaceEmptyState(
                  icon: Icons.cloud_off_rounded,
                  title: 'Could Not Load Meetings',
                  subtitle: state.error!,
                  actionLabel: 'Retry',
                  onAction: () => context
                      .read<MeetingRoomCubit>()
                      .watchMeetings(widget.projectId),
                ),
              );
            } else if (state.meetings.isEmpty) {
              content = SingleChildScrollView(
                padding: EdgeInsets.all(AppDesign.padding),
                child: WorkspaceEmptyState(
                  icon: Icons.event_note_outlined,
                  title: 'No Meetings Scheduled',
                  subtitle: canCreateMeetings
                      ? 'Schedule a team standup, planning session, or review.'
                      : 'The project leader will schedule team meetings here.',
                  actionLabel: canCreateMeetings ? 'Schedule Meeting' : null,
                  onAction: canCreateMeetings
                      ? () => _showCreateMeetingSheet(context)
                      : null,
                ),
              );
            } else {
              final upcomingMeetings =
                  state.meetings
                      .where(
                        (m) =>
                            m.phaseAt(now) == MeetingPhase.upcoming ||
                            m.phaseAt(now) == MeetingPhase.live,
                      )
                      .toList()
                    ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
              final pastMeetings =
                  state.meetings
                      .where(
                        (m) =>
                            m.phaseAt(now) == MeetingPhase.ended ||
                            m.phaseAt(now) == MeetingPhase.cancelled,
                      )
                      .toList()
                    ..sort((a, b) => b.scheduledAt.compareTo(a.scheduledAt));

              content = SingleChildScrollView(
                padding: EdgeInsets.all(AppDesign.padding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (upcomingMeetings.isNotEmpty) ...[
                      WorkspaceSectionHeader(
                        title: 'Upcoming Meetings',
                        count: upcomingMeetings.length,
                      ),
                      SizedBox(height: 10.h),
                      ...upcomingMeetings.map(
                        (m) => Padding(
                          padding: EdgeInsets.only(bottom: 12.h),
                          child: _MeetingCard(
                            meeting: m,
                            now: now,
                            isNextMeeting:
                                m.id ==
                                    upcomingMeetings
                                        .firstWhere(
                                          (item) =>
                                              item.phaseAt(now) ==
                                              MeetingPhase.upcoming,
                                          orElse: () => upcomingMeetings.first,
                                        )
                                        .id &&
                                m.phaseAt(now) == MeetingPhase.upcoming,
                            projectId: widget.projectId,
                            actorId: widget.actorId,
                            isPrimaryLeader: isPrimaryLeader,
                            canManageMeetings: canManageMeetings,
                            canSyncCalendar: state.googleConnected,
                            onOpenDetails: () =>
                                _openMeetingDetails(context, m),
                            onReschedule: () =>
                                _showRescheduleMeetingSheet(context, m),
                            onSetStatus: (status) => _confirmAndUpdateStatus(
                              context,
                              meetingId: m.id,
                              nextStatus: status,
                              title: status == MeetingStatus.cancelled
                                  ? 'Cancel Meeting?'
                                  : 'Complete Meeting?',
                              message: status == MeetingStatus.cancelled
                                  ? 'Cancelled meetings cannot be reopened.'
                                  : 'Completed meetings cannot be reopened.',
                            ),
                          ),
                        ),
                      ),
                      if (pastMeetings.isNotEmpty) SizedBox(height: 16.h),
                    ],
                    if (pastMeetings.isNotEmpty) ...[
                      WorkspaceSectionHeader(
                        title: 'Past Meetings',
                        count: pastMeetings.length,
                      ),
                      SizedBox(height: 10.h),
                      ...pastMeetings.map(
                        (m) => Padding(
                          padding: EdgeInsets.only(bottom: 12.h),
                          child: _MeetingCard(
                            meeting: m,
                            now: now,
                            projectId: widget.projectId,
                            actorId: widget.actorId,
                            isPrimaryLeader: isPrimaryLeader,
                            canManageMeetings: canManageMeetings,
                            canSyncCalendar: state.googleConnected,
                            onOpenDetails: () =>
                                _openMeetingDetails(context, m),
                            onReschedule: () =>
                                _showRescheduleMeetingSheet(context, m),
                            onSetStatus: (status) => _confirmAndUpdateStatus(
                              context,
                              meetingId: m.id,
                              nextStatus: status,
                              title: status == MeetingStatus.cancelled
                                  ? 'Cancel Meeting?'
                                  : 'Complete Meeting?',
                              message: status == MeetingStatus.cancelled
                                  ? 'Cancelled meetings cannot be reopened.'
                                  : 'Completed meetings cannot be reopened.',
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            }

            return Column(
              children: [
                _GoogleCalendarBanner(
                  connected: state.googleConnected,
                  accountSignedIn: state.googleAccountSignedIn,
                  email: state.googleEmail,
                  requiresReconnect: state.googleRequiresReconnect,
                  statusUnavailable: state.googleStatusUnavailable,
                  connectionError: state.googleConnectionError,
                  onboardingDismissed: _googleOnboardingDismissed,
                  onConnect: () async {
                    final cubit = context.read<MeetingRoomCubit>();
                    final connected = await cubit.connectGoogleCalendar();
                    if (connected && context.mounted) {
                      await _refreshConnectionStatus();
                    }
                  },
                  onRetry: _refreshConnectionStatus,
                  onDismiss: _dismissGoogleOnboarding,
                  onDisconnect: () async {
                    final disconnect = await showDialog<bool>(
                      context: context,
                      builder: (dialogContext) => AlertDialog(
                        title: const Text('Disconnect Google Calendar?'),
                        content: const Text(
                          'T2MNA will remove its saved authorization. Existing Google Calendar events and meeting history will remain.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () =>
                                Navigator.pop(dialogContext, false),
                            child: const Text('Keep connected'),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.pop(dialogContext, true),
                            child: const Text('Disconnect'),
                          ),
                        ],
                      ),
                    );
                    if (disconnect == true && context.mounted) {
                      await context.read<MeetingRoomCubit>().disconnectGoogle();
                    }
                  },
                ),
                if (_pendingRecoveries.isNotEmpty)
                  Padding(
                    padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 0),
                    child: _PendingMeetingRecoveryPanel(
                      operations: _pendingRecoveries,
                      recoveringMeetingId: _recoveringMeetingId,
                      canRecover: state.googleConnected && !state.submitting,
                      onRecover: (operation) =>
                          _recoverPendingMeeting(context, operation),
                    ),
                  ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () => context
                        .read<MeetingRoomCubit>()
                        .refreshMeetings(widget.projectId),
                    child: content,
                  ),
                ),
              ],
            );
          },
        ),
      ),
      ),
    );
  }

  Future<void> _showCreateMeetingSheet(BuildContext context) async {
    if (!canCreateMeetings) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You do not have permission to schedule meetings.'),
        ),
      );
      return;
    }
    final connection = context.read<MeetingRoomCubit>().state;
    if (!connection.googleConnected ||
        !connection.googleCalendarPermissionGranted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Connect Google Calendar before scheduling a meeting.'),
        ),
      );
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    if (!context.mounted) return;
    final pendingStore = PendingMeetingCreationStore(prefs);
    final cubit = context.read<MeetingRoomCubit>();
    final participants = await cubit.loadProjectParticipants(
      projectId: projectId,
      actorId: actorId,
    );
    if (!context.mounted) return;
    final firstDate = pickerFirstDate();
    final lastDate = pickerLastDate();
    var selectedDate = defaultCreateDate();
    var selectedTime = defaultCreateTime;
    var selectedDuration = defaultCreateDuration;
    final selectedParticipantIds = <String>{};
    final random = Random.secure();
    var submitting = false;
    String? formError;
    PendingMeetingCreation? activeOperation;

    // Controllers are owned by _MeetingFormControllers (disposed with the
    // sheet's widget tree, after the exit animation), NOT here: disposing right
    // after `await showModalBottomSheet` crashes because the TextFields are
    // still on screen while the sheet animates out.
    {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        isDismissible: true,
        enableDrag: true,
        showDragHandle: true,
        useSafeArea: true,
        clipBehavior: Clip.antiAlias,
        builder: (sheetCtx) => _MeetingFormControllers(
          builder: (sheetCtx, titleCtrl, agendaCtrl) => StatefulBuilder(
            builder: (ctx, setSheetState) {
              final localStart = combineDateAndTime(selectedDate, selectedTime);
              final formattedDate =
                  '${localStart.year}-${localStart.month.toString().padLeft(2, '0')}-${localStart.day.toString().padLeft(2, '0')}';
              final formattedTime = selectedTime.format(ctx);

              return PopScope(
                canPop: !submitting,
                onPopInvokedWithResult: (didPop, result) {
                  if (!didPop && submitting && ctx.mounted && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Meeting creation is in progress. Please wait for it to finish.',
                        ),
                      ),
                    );
                  }
                },
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    16.w,
                    16.h,
                    16.w,
                    MediaQuery.of(ctx).viewInsets.bottom + 16.h,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Schedule New Meeting',
                              style: WorkspaceTokens.headingStyle(
                                context: ctx,
                                fontSize: 17.sp,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Close',
                            onPressed: submitting
                                ? null
                                : () => Navigator.of(ctx).pop(),
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                      SizedBox(height: 12.h),
                      TextField(
                        controller: titleCtrl,
                        enabled: !submitting,
                        decoration: const InputDecoration(
                          labelText: 'Meeting title *',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      SizedBox(height: 10.h),
                      TextField(
                        controller: agendaCtrl,
                        enabled: !submitting,
                        decoration: const InputDecoration(
                          labelText: 'Agenda (optional)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      SizedBox(height: 10.h),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: submitting
                                  ? null
                                  : () async {
                                      final picked = await showDatePicker(
                                        context: ctx,
                                        initialDate: clampPickerDate(
                                          selectedDate,
                                          firstDate,
                                          lastDate,
                                        ),
                                        firstDate: firstDate,
                                        lastDate: lastDate,
                                      );
                                      if (picked != null && ctx.mounted) {
                                        setSheetState(() {
                                          selectedDate = dateOnly(picked);
                                          formError = null;
                                        });
                                      }
                                    },
                              icon: const Icon(
                                Icons.calendar_today_outlined,
                                size: 16,
                              ),
                              label: Text(formattedDate),
                            ),
                          ),
                          SizedBox(width: 8.w),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: submitting
                                  ? null
                                  : () async {
                                      final picked = await showTimePicker(
                                        context: ctx,
                                        initialTime: selectedTime,
                                      );
                                      if (picked != null && ctx.mounted) {
                                        setSheetState(() {
                                          selectedTime = picked;
                                          formError = null;
                                        });
                                      }
                                    },
                              icon: const Icon(
                                Icons.access_time_rounded,
                                size: 16,
                              ),
                              label: Text(formattedTime),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 10.h),
                      Wrap(
                        spacing: 8.w,
                        children: durationOptions
                            .map(
                              (d) => ChoiceChip(
                                label: Text(formatDurationChip(d)),
                                selected: selectedDuration == d,
                                onSelected: submitting
                                    ? null
                                    : (_) => setSheetState(() {
                                        selectedDuration = d;
                                        formError = null;
                                      }),
                              ),
                            )
                            .toList(),
                      ),
                      SizedBox(height: 8.h),
                      ExpansionTile(
                        tilePadding: EdgeInsets.zero,
                        childrenPadding: EdgeInsets.only(bottom: 6.h),
                        title: Text(
                          'Invite participants (${selectedParticipantIds.length})',
                          style: WorkspaceTokens.cardTitleStyle(
                            context: ctx,
                            fontSize: 13.sp,
                          ),
                        ),
                        subtitle: Text(
                          participants.isEmpty
                              ? 'No other project members available'
                              : 'Choose project members to invite by email',
                          style: WorkspaceTokens.captionStyle(context: ctx),
                        ),
                        children: participants.isEmpty
                            ? [
                                Padding(
                                  padding: EdgeInsets.all(8.w),
                                  child: const Text(
                                    'You can schedule without additional participants.',
                                  ),
                                ),
                              ]
                            : participants.map((participant) {
                                final selected = selectedParticipantIds
                                    .contains(participant.userId);
                                return CheckboxListTile(
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  value: selected,
                                  title: Text(participant.displayName),
                                  subtitle: Text(
                                    participant.email.isEmpty
                                        ? 'Email unavailable — member will not receive an invitation'
                                        : participant.email,
                                  ),
                                  onChanged: submitting
                                      ? null
                                      : (checked) => setSheetState(() {
                                          if (checked == true) {
                                            if (selectedParticipantIds.length >=
                                                49) {
                                              formError = 'A meeting can include at most 50 people, including you.';
                                              return;
                                            }
                                            selectedParticipantIds.add(
                                              participant.userId,
                                            );
                                          } else {
                                            selectedParticipantIds.remove(
                                              participant.userId,
                                            );
                                          }
                                          formError = null;
                                        }),
                                );
                              }).toList(),
                      ),
                      if (formError != null) ...[
                        SizedBox(height: 8.h),
                        Text(
                          formError!,
                          style: TextStyle(
                            color: AppColors.redColor,
                            fontSize: 12.sp,
                          ),
                        ),
                      ],
                      SizedBox(height: 14.h),
                      WorkspacePrimaryButton(
                        label: 'Schedule Meeting',
                        isLoading: submitting,
                        onPressed: submitting
                            ? null
                            : () async {
                                final title = titleCtrl.text.trim();
                                final agenda = agendaCtrl.text.trim();
                                if (title.isEmpty) {
                                  setSheetState(
                                    () => formError =
                                        'Meeting title is required.',
                                  );
                                  return;
                                }
                                final scheduledAtUtc = localStart.toUtc();
                                final validationError = validateFutureStart(
                                  scheduledAtUtc,
                                );
                                if (validationError != null) {
                                  setSheetState(
                                    () => formError = validationError,
                                  );
                                  return;
                                }

                                setSheetState(() {
                                  submitting = true;
                                  formError = null;
                                });
                                try {
                                  // A new sheet is always a new user intent.
                                  // Only retry the operation created in this exact
                                  // sheet; never match against an older persisted
                                  // operation, even when all fields are identical.
                                  final current = activeOperation;
                                  final operation =
                                      current != null &&
                                          current.hasSamePayload(
                                            title: title,
                                            agenda: agenda,
                                            scheduledAtUtc: scheduledAtUtc,
                                            durationMinutes: selectedDuration,
                                            participantIds:
                                                selectedParticipantIds.toList(),
                                          )
                                      ? current
                                      : PendingMeetingCreation(
                                          meetingId:
                                              'mtg_${DateTime.now().microsecondsSinceEpoch}_${random.nextInt(1 << 32)}',
                                          title: title,
                                          agenda: agenda,
                                          scheduledAtUtc: scheduledAtUtc,
                                          durationMinutes: selectedDuration,
                                          participantIds: selectedParticipantIds
                                              .toList(),
                                        );
                                  activeOperation = operation;
                                  await pendingStore.write(
                                    projectId,
                                    actorId,
                                    operation,
                                  );
                                  final ok = await cubit
                                      .createMeetingWithGoogleMeet(
                                        projectId: projectId,
                                        meetingId: operation.meetingId,
                                        actorId: actorId,
                                        title: title,
                                        agenda: agenda,
                                        scheduledAtUtc: scheduledAtUtc,
                                        durationMinutes: selectedDuration,
                                        participantIds:
                                            operation.participantIds,
                                      );
                                  if (ok) {
                                    // The Calendar event and Firestore record are
                                    // already committed. A local cleanup failure
                                    // must not turn success into a false failure.
                                    try {
                                      await pendingStore.clear(
                                        projectId,
                                        actorId,
                                        operation.meetingId,
                                      );
                                    } catch (_) {
                                      // The unique operation ID prevents this
                                      // stale local record from being reused.
                                    }
                                    if (!ctx.mounted) return;
                                    setSheetState(() => submitting = false);
                                    // Let PopScope rebuild with canPop=true before
                                    // asking the modal route to close.
                                    await WidgetsBinding.instance.endOfFrame;
                                    if (ctx.mounted) Navigator.of(ctx).pop();
                                  } else if (ctx.mounted) {
                                    setSheetState(() => submitting = false);
                                  }
                                } catch (error) {
                                  if (!ctx.mounted) return;
                                  setSheetState(() {
                                    submitting = false;
                                    formError =
                                        'Could not schedule meeting: $error';
                                  });
                                }
                              },
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      );
      await _loadPendingRecoveries();
    }
  }

  Future<void> _showRescheduleMeetingSheet(
    BuildContext context,
    WorkspaceMeetingModel meeting,
  ) async {
    final cubit = context.read<MeetingRoomCubit>();
    final localInitial = meeting.scheduledAt.toLocal();
    final firstDate = pickerFirstDate();
    final lastDate = pickerLastDate();
    final wasClampedToToday = dateOnly(localInitial).isBefore(firstDate);
    final fallbackStart = DateTime.now().add(const Duration(minutes: 30));
    var selectedDate = wasClampedToToday
        ? clampPickerDate(fallbackStart, firstDate, lastDate)
        : clampPickerDate(localInitial, firstDate, lastDate);
    var selectedTime = TimeOfDay.fromDateTime(
      wasClampedToToday ? fallbackStart : localInitial,
    );
    var selectedDuration = meeting.durationMinutes;
    String? formError;
    var submitting = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final localStart = combineDateAndTime(selectedDate, selectedTime);
          final formattedDate =
              '${localStart.year}-${localStart.month.toString().padLeft(2, '0')}-${localStart.day.toString().padLeft(2, '0')}';
          final formattedTime = selectedTime.format(ctx);
          final availableDurations = durationOptionsIncluding(
            meeting.durationMinutes,
          );

          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              16.w,
              16.h,
              16.w,
              MediaQuery.of(ctx).viewInsets.bottom + 16.h,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Reschedule: ${meeting.title}',
                  style: WorkspaceTokens.headingStyle(
                    context: ctx,
                    fontSize: 16.sp,
                  ),
                ),
                SizedBox(height: 12.h),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: clampPickerDate(
                              selectedDate,
                              firstDate,
                              lastDate,
                            ),
                            firstDate: firstDate,
                            lastDate: lastDate,
                          );
                          if (picked != null && ctx.mounted) {
                            setSheetState(() {
                              selectedDate = dateOnly(picked);
                              formError = null;
                            });
                          }
                        },
                        icon: const Icon(
                          Icons.calendar_today_outlined,
                          size: 16,
                        ),
                        label: Text(formattedDate),
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final picked = await showTimePicker(
                            context: ctx,
                            initialTime: selectedTime,
                          );
                          if (picked != null && ctx.mounted) {
                            setSheetState(() {
                              selectedTime = picked;
                              formError = null;
                            });
                          }
                        },
                        icon: const Icon(Icons.access_time_rounded, size: 16),
                        label: Text(formattedTime),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 10.h),
                Wrap(
                  spacing: 8.w,
                  children: availableDurations
                      .map(
                        (d) => ChoiceChip(
                          label: Text(formatDurationChip(d)),
                          selected: selectedDuration == d,
                          onSelected: (_) => setSheetState(() {
                            selectedDuration = d;
                            formError = null;
                          }),
                        ),
                      )
                      .toList(),
                ),
                if (formError != null) ...[
                  SizedBox(height: 8.h),
                  Text(
                    formError!,
                    style: TextStyle(
                      color: AppColors.redColor,
                      fontSize: 12.sp,
                    ),
                  ),
                ],
                SizedBox(height: 14.h),
                WorkspacePrimaryButton(
                  label: 'Save Schedule',
                  isLoading: submitting,
                  onPressed: submitting
                      ? null
                      : () async {
                          final validationError = validateFutureStart(
                            toUtc(localStart),
                          );
                          if (validationError != null) {
                            setSheetState(() => formError = validationError);
                            return;
                          }
                          setSheetState(() => submitting = true);
                          final ok = await cubit
                              .updateMeetingWithGoogleCalendar(
                                projectId: projectId,
                                meetingId: meeting.id,
                                actorId: actorId,
                                scheduledAtUtc: localStart.toUtc(),
                                durationMinutes: selectedDuration,
                              );
                          if (!ctx.mounted) return;
                          if (ok) {
                            Navigator.pop(ctx);
                          } else {
                            setSheetState(() => submitting = false);
                          }
                        },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _confirmAndUpdateStatus(
    BuildContext context, {
    required String meetingId,
    required MeetingStatus nextStatus,
    required String title,
    required String message,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      try {
        await context.read<MeetingRoomCubit>().updateStatus(
          projectId: projectId,
          meetingId: meetingId,
          actorId: actorId,
          nextStatus: nextStatus,
        );
      } catch (error) {
        if (!context.mounted) return;
        AppToast.showToast(
          context: context,
          title: nextStatus == MeetingStatus.cancelled
              ? 'Could not cancel meeting'
              : 'Could not update meeting',
          description: error.toString(),
          type: ToastificationType.error,
        );
      }
    }
  }
}

/// Owns the create-meeting text controllers so they are disposed only when the
/// bottom sheet's widget tree is actually removed (after the close animation).
class _MeetingFormControllers extends StatefulWidget {
  const _MeetingFormControllers({required this.builder});

  final Widget Function(
    BuildContext context,
    TextEditingController title,
    TextEditingController agenda,
  )
  builder;

  @override
  State<_MeetingFormControllers> createState() =>
      _MeetingFormControllersState();
}

class _MeetingFormControllersState extends State<_MeetingFormControllers> {
  final TextEditingController _title = TextEditingController();
  final TextEditingController _agenda = TextEditingController();

  @override
  void dispose() {
    _title.dispose();
    _agenda.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, _title, _agenda);
}

class _PendingMeetingRecoveryPanel extends StatelessWidget {
  const _PendingMeetingRecoveryPanel({
    required this.operations,
    required this.recoveringMeetingId,
    required this.canRecover,
    required this.onRecover,
  });

  final List<PendingMeetingCreation> operations;
  final String? recoveringMeetingId;
  final bool canRecover;
  final ValueChanged<PendingMeetingCreation> onRecover;

  @override
  Widget build(BuildContext context) {
    return WorkspaceSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.sync_problem_rounded,
                color: AppColors.orangeColor,
                size: 18.sp,
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  'A previous meeting needs recovery',
                  style: WorkspaceTokens.cardTitleStyle(
                    context: context,
                    fontSize: 13.sp,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 5.h),
          Text(
            canRecover
                ? 'This retries the saved operation only. New meetings always get a new ID.'
                : 'Connect Google Calendar to resume this saved operation.',
            style: WorkspaceTokens.captionStyle(context: context),
          ),
          SizedBox(height: 10.h),
          ...operations.map((operation) {
            final busy = recoveringMeetingId == operation.meetingId;
            return Padding(
              padding: EdgeInsets.only(bottom: 6.h),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      operation.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: WorkspaceTokens.cardTitleStyle(
                        context: context,
                        fontSize: 12.sp,
                      ),
                    ),
                  ),
                  SizedBox(width: 8.w),
                  WorkspaceSecondaryButton(
                    label: busy ? 'Retrying…' : 'Resume',
                    compact: true,
                    fullWidth: false,
                    tinted: true,
                    icon: busy ? Icons.sync : Icons.refresh_rounded,
                    onPressed:
                        !canRecover || busy || recoveringMeetingId != null
                        ? null
                        : () => onRecover(operation),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _MeetingLinkStatus extends StatelessWidget {
  const _MeetingLinkStatus({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final (icon, label, color, background) = switch (status) {
      'pending_conference' || 'creating' => (
        Icons.hourglass_top_rounded,
        'Google Meet link is being prepared',
        AppColors.orangeColor,
        const Color(0xFFFFF1E4),
      ),
      'recovery_required' => (
        Icons.sync_problem_rounded,
        'Meet link needs a retry to finish syncing',
        AppColors.redColor,
        const Color(0xFFFFEEEE),
      ),
      _ => (
        Icons.info_outline_rounded,
        'Google Meet link is not available yet',
        AppColors.greyColor,
        const Color(0xFFF1F5F9),
      ),
    };

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15.sp, color: color),
          SizedBox(width: 6.w),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 11.5.sp,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MeetingCard extends StatelessWidget {
  const _MeetingCard({
    required this.meeting,
    required this.now,
    this.isNextMeeting = false,
    required this.projectId,
    required this.actorId,
    this.isPrimaryLeader = false,
    this.canManageMeetings = false,
    required this.canSyncCalendar,
    required this.onOpenDetails,
    required this.onReschedule,
    required this.onSetStatus,
  });

  final WorkspaceMeetingModel meeting;
  final DateTime now;
  final bool isNextMeeting;
  final String projectId;
  final String actorId;
  final bool isPrimaryLeader;
  final bool canManageMeetings;
  final bool canSyncCalendar;
  final VoidCallback onOpenDetails;
  final VoidCallback onReschedule;
  final ValueChanged<MeetingStatus> onSetStatus;

  @override
  Widget build(BuildContext context) {
    final canManage =
        meeting.organizerId == actorId || isPrimaryLeader || canManageMeetings;
    final canManageCalendar =
        WorkspacePermissionPolicy.canManageMeetingCalendar(
          actorId: actorId,
          organizerId: meeting.organizerId,
          hasMeetingManagementAccess: canManage,
          actorCalendarConnected: canSyncCalendar,
        );

    final statusBadge = switch (meeting.phaseAt(now)) {
      MeetingPhase.upcoming => const WorkspaceStatusBadge(
        label: 'Scheduled',
        color: AppColors.orangeColor,
        backgroundColor: Color(0xFFFFF1E4),
        showDot: true,
      ),
      MeetingPhase.live => const WorkspaceStatusBadge(
        label: 'Ongoing',
        color: AppColors.greenColor,
        backgroundColor: AppColors.lightGreenColor,
        showDot: true,
      ),
      MeetingPhase.ended => const WorkspaceStatusBadge(
        label: 'Ended',
        color: AppColors.primaryColor,
        backgroundColor: AppColors.lightPurpleColor,
        showDot: true,
      ),
      MeetingPhase.cancelled => const WorkspaceStatusBadge(
        label: 'Cancelled',
        color: AppColors.greyColor,
        backgroundColor: Color(0xFFF1F5F9),
        showDot: true,
      ),
    };

    return WorkspaceSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      meeting.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: WorkspaceTokens.cardTitleStyle(
                        context: context,
                        fontSize: 15.sp,
                      ),
                    ),
                    if (isNextMeeting) ...[
                      SizedBox(height: 4.h),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 8.w,
                          vertical: 3.h,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(20.r),
                        ),
                        child: Text(
                          'NEXT MEETING',
                          style: TextStyle(
                            color: Theme.of(context)
                                .colorScheme
                                .onPrimaryContainer,
                            fontWeight: FontWeight.w700,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ],
                    SizedBox(height: 2.h),
                    Text(
                      '${MaterialLocalizations.of(context).formatMediumDate(meeting.scheduledAt.toLocal())} · ${TimeOfDay.fromDateTime(meeting.scheduledAt.toLocal()).format(context)} – ${TimeOfDay.fromDateTime(meeting.endsAt.toLocal()).format(context)}',
                      style: WorkspaceTokens.captionStyle(
                        context: context,
                        fontSize: 12.sp,
                      ).copyWith(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              statusBadge,
            ],
          ),
          if (meeting.agenda.isNotEmpty) ...[
            SizedBox(height: 6.h),
            Text(
              meeting.agenda,
              style: WorkspaceTokens.captionStyle(
                context: context,
                fontSize: 12.sp,
              ),
            ),
          ],
          SizedBox(height: 8.h),
          Wrap(
            spacing: 12.w,
            runSpacing: 6.h,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              WorkspaceTagPill(
                label: '${meeting.durationMinutes} mins',
                icon: Icons.schedule_rounded,
              ),
              WorkspaceTagPill(
                label: '${meeting.participantIds.length} participants',
                icon: Icons.people_outline_rounded,
              ),
            ],
          ),
          if (meeting.meetingUrl.trim().isEmpty &&
              meeting.calendarSyncStatus != null &&
              meeting.status != MeetingStatus.cancelled) ...[
            SizedBox(height: 10.h),
            _MeetingLinkStatus(status: meeting.calendarSyncStatus!),
          ],
          if (meeting.phaseAt(now) == MeetingPhase.ended) ...[
            SizedBox(height: 8.h),
            const Text('Meeting ended. This meeting has already finished.'),
          ],
          if (meeting.canJoinAt(now)) ...[
            SizedBox(height: 10.h),
            Wrap(
              spacing: 8.w,
              runSpacing: 6.h,
              children: [
                if (meeting.canJoinAt(now))
                  WorkspacePrimaryButton(
                    label: 'Join Meeting',
                    compact: true,
                    fullWidth: false,
                    icon: Icons.open_in_new_rounded,
                    onPressed: () {
                      if (meeting.isJoinable) {
                        ExternalLinkService.openWithFeedback(
                          context,
                          meeting.meetingUrl,
                        );
                      }
                    },
                  ),
                WorkspaceSecondaryButton(
                  label: 'Copy Link',
                  compact: true,
                  fullWidth: false,
                  tinted: true,
                  icon: Icons.copy_rounded,
                  onPressed: () async {
                    if (!meeting.isJoinable) return;
                    try {
                      await Clipboard.setData(
                        ClipboardData(text: meeting.meetingUrl.trim()),
                      );
                      if (context.mounted) {
                        AppToast.showToast(
                          context: context,
                          title: 'Meeting Room',
                          description: 'Meeting link copied.',
                          type: ToastificationType.success,
                        );
                      }
                    } catch (error) {
                      if (context.mounted) {
                        AppToast.showToast(
                          context: context,
                          title: 'Could not copy link',
                          description: error.toString(),
                          type: ToastificationType.error,
                        );
                      }
                    }
                  },
                ),
              ],
            ),
          ],
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: onOpenDetails,
              icon: const Icon(Icons.info_outline_rounded, size: 17),
              label: const Text('Meeting details'),
            ),
          ),
          if (canManage &&
              (meeting.status == MeetingStatus.scheduled ||
                  meeting.status == MeetingStatus.ongoing)) ...[
            SizedBox(height: 10.h),
            const Divider(height: 1),
            SizedBox(height: 10.h),
            Wrap(
              spacing: 8.w,
              runSpacing: 6.h,
              children: [
                if (meeting.status == MeetingStatus.scheduled)
                  WorkspaceSecondaryButton(
                    label: 'Start',
                    compact: true,
                    fullWidth: false,
                    tinted: true,
                    icon: Icons.play_arrow_rounded,
                    onPressed: () =>
                        context.read<MeetingRoomCubit>().updateStatus(
                          projectId: projectId,
                          meetingId: meeting.id,
                          actorId: actorId,
                          nextStatus: MeetingStatus.ongoing,
                        ),
                  ),
                WorkspaceSecondaryButton(
                  label: 'Reschedule',
                  compact: true,
                  fullWidth: false,
                  icon: Icons.edit_calendar_rounded,
                  onPressed: canManageCalendar ? onReschedule : null,
                ),
                WorkspaceSecondaryButton(
                  label: 'Complete',
                  compact: true,
                  fullWidth: false,
                  icon: Icons.check_rounded,
                  onPressed: () => onSetStatus(MeetingStatus.completed),
                ),
                WorkspaceSecondaryButton(
                  label: 'Cancel',
                  compact: true,
                  fullWidth: false,
                  foregroundColor: AppColors.redColor,
                  icon: Icons.close_rounded,
                  onPressed: canManageCalendar
                      ? () => onSetStatus(MeetingStatus.cancelled)
                      : null,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _GoogleCalendarBanner extends StatelessWidget {
  const _GoogleCalendarBanner({
    required this.connected,
    required this.accountSignedIn,
    required this.email,
    required this.requiresReconnect,
    required this.statusUnavailable,
    required this.connectionError,
    required this.onboardingDismissed,
    required this.onConnect,
    required this.onRetry,
    required this.onDismiss,
    required this.onDisconnect,
  });

  final bool connected;
  final bool accountSignedIn;
  final String email;
  final bool requiresReconnect;
  final bool statusUnavailable;
  final String? connectionError;
  final bool onboardingDismissed;
  final VoidCallback onConnect;
  final VoidCallback onRetry;
  final VoidCallback onDismiss;
  final VoidCallback onDisconnect;

  @override
  Widget build(BuildContext context) {
    final IconData icon;
    final Color iconColor;
    final String message;
    final String actionLabel;
    final VoidCallback? onAction;

    if (connected) {
      icon = Icons.check_circle_outline;
      iconColor = AppColors.greenColor;
      message =
          'Google Calendar connected${email.isNotEmpty ? ' ($email)' : ''}';
      actionLabel = 'Disconnect';
      onAction = onDisconnect;
    } else if (accountSignedIn) {
      icon = Icons.lock_outline_rounded;
      iconColor = AppColors.orangeColor;
      message = 'Google account selected. Calendar permission is required.';
      actionLabel = 'Authorize Calendar';
      onAction = onConnect;
    } else if (requiresReconnect) {
      icon = Icons.link_off_rounded;
      iconColor = AppColors.orangeColor;
      message = 'Google Calendar session expired. Reconnect required.';
      actionLabel = 'Reconnect';
      onAction = onConnect;
    } else if (statusUnavailable) {
      icon = Icons.cloud_off_rounded;
      iconColor = AppColors.orangeColor;
      message = connectionError ?? 'Google Calendar status is unavailable. Retry to check the server connection.';
      actionLabel = 'Retry';
      onAction = onRetry;
    } else {
      icon = Icons.link_outlined;
      iconColor = AppColors.primaryColor;
      message =
          connectionError ?? 'Connect Google Calendar to generate Meet links.';
      actionLabel = 'Connect';
      onAction = onConnect;
    }

    final showOnboarding =
        !connected &&
        !requiresReconnect &&
        !statusUnavailable &&
        !onboardingDismissed;

    return Container(
      margin: EdgeInsets.fromLTRB(
        AppDesign.padding,
        12.h,
        AppDesign.padding,
        0,
      ),
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: iconColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14.r),
      ),
      child: showOnboarding
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, color: iconColor, size: 20.sp),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: Text(
                        'Connect Google Calendar',
                        style: WorkspaceTokens.cardTitleStyle(
                          context: context,
                          fontSize: 14.sp,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 8.h),
                Text(
                  'Create project events and Google Meet links from T2MNA. Google will ask you to approve access securely.',
                  style: WorkspaceTokens.captionStyle(
                    context: context,
                    fontSize: 12.sp,
                  ),
                ),
                SizedBox(height: 6.h),
                Wrap(
                  spacing: 8.w,
                  children: [
                    TextButton(
                      onPressed: onConnect,
                      child: const Text('Connect Google Calendar'),
                    ),
                    TextButton(
                      onPressed: onDismiss,
                      child: const Text('Not now'),
                    ),
                  ],
                ),
              ],
            )
          : Row(
              children: [
                Icon(icon, color: iconColor, size: 20.sp),
                SizedBox(width: 10.w),
                Expanded(
                  child: Text(
                    message,
                    style: WorkspaceTokens.captionStyle(
                      context: context,
                      fontSize: 12.sp,
                    ),
                  ),
                ),
                TextButton(onPressed: onAction, child: Text(actionLabel)),
              ],
            ),
    );
  }
}
