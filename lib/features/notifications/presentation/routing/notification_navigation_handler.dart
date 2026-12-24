import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:t2mna/core/routes/app_routes.dart';
import 'package:t2mna/core/routes/routes_name.dart';
import 'package:t2mna/core/services/deep_link_service.dart';
import 'package:t2mna/features/home/presentation/views/application_details_screen.dart';
import 'package:t2mna/features/leader_workspace/presentation/screens/leader_workspace_screen.dart';
import 'package:t2mna/features/notifications/domain/entities/app_notification_entity.dart';
import 'package:t2mna/features/notifications/domain/usecases/notification_usecases.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';

class NotificationNavigationHandler {
  NotificationNavigationHandler({
    required this._navigatorKey,
    required this._markNotificationRead,
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance;

  final GlobalKey<NavigatorState> _navigatorKey;
  final MarkNotificationReadUseCase _markNotificationRead;
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  Map<String, dynamic>? _pendingPayload;
  bool _navigationReady = false;
  String? _lastPayloadKey;

  /// Called after TeamnaApp has mounted its Navigator.
  Future<void> markNavigationReady() async {
    _navigationReady = true;
    final pending = _pendingPayload;
    _pendingPayload = null;
    if (pending != null) await handlePushPayload(pending);
  }

  Future<void> handleNotificationTap(AppNotificationEntity notification) async {
    if (!notification.isRead && notification.id.isNotEmpty) {
      await _markNotificationRead(notification.id);
    }

    await _navigateByTarget(
      // A project owner must always land on the actual Applications tab for
      // this event, even when an older stored payload used the generic
      // workspace target.
      target: notification.type == NotificationType.applicationCreated
          ? 'project_applications'
          : notification.navigationTarget ?? '',
      projectId: notification.projectId,
      applicationId: notification.applicationId,
    );
  }

  Future<void> handlePushPayload(Map<String, dynamic> payload) async {
    if (!_navigationReady || _navigatorKey.currentState == null) {
      _pendingPayload = Map<String, dynamic>.from(payload);
      return;
    }
    final key = payload['notificationId']?.toString().trim().isNotEmpty == true
        ? payload['notificationId'].toString().trim()
        : '${payload['type']}:${payload['projectId']}:${payload['applicationId']}:${payload['taskId']}:${payload['handoffId']}';
    if (key == _lastPayloadKey) return;
    _lastPayloadKey = key;
    final notificationId = payload['notificationId']?.toString().trim() ?? '';
    if (notificationId.isNotEmpty) {
      try {
        await _markNotificationRead(notificationId);
      } catch (_) {}
    }

    final type = payload['type']?.toString().trim().toLowerCase();
    final target = type == 'application_created'
        ? 'project_applications'
        : payload['navigationTarget']?.toString().trim() ??
              _targetForType(type);
    await _navigateByTarget(
      target: target,
      projectId: payload['projectId']?.toString().trim(),
      applicationId: payload['applicationId']?.toString().trim(),
    );
  }

  String _targetForType(String? rawType) {
    switch ((rawType ?? '').trim().toLowerCase()) {
      case 'application_received':
      case 'application_created':
        return 'project_applications';
      case 'member_added':
      case 'member_joined':
      case 'member_role_changed':
      case 'handoff_received':
      case 'handoff_created':
      case 'handoff_updated':
        return 'project_workspace';
      case 'task_assigned':
      case 'task_status_changed':
      case 'task_completed':
      case 'task_updated':
      case 'task_comment':
      case 'task_comment_created':
        return 'task_board';
      case 'application_accepted':
      case 'application_rejected':
        return 'application_details';
      case 'member_removed':
        return 'notifications';
      case 'meeting_created':
      case 'meeting_rescheduled':
      case 'meeting_cancelled':
      case 'meeting_reminder':
        return 'project_meeting_room';
      default:
        return 'notifications';
    }
  }

  Future<void> _navigateByTarget({
    required String target,
    String? projectId,
    String? applicationId,
  }) async {
    final navigator = _navigatorKey.currentState;
    if (navigator == null) return;

    if (target == 'application_details' &&
        applicationId != null &&
        applicationId.isNotEmpty) {
      navigator.pushNamed(
        RouteNames.applicationDetails,
        arguments: ApplicationDetailsArguments(applicationId: applicationId),
      );
      return;
    }

    if (target == 'project_meeting_room' &&
        projectId != null &&
        projectId.isNotEmpty) {
      final workspace = await _fetchWorkspaceIfAccessible(projectId);
      if (workspace == null) {
        _showUnavailableMessage('This project is no longer accessible.');
        return;
      }
      final uid = _auth.currentUser?.uid ?? '';
      navigator.pushNamed(
        RouteNames.meetingRoom,
        arguments: MeetingRoomRouteArguments(
          projectId: workspace.id,
          actorId: uid,
          isPrimaryLeader: workspace.createdByUserId == uid,
          canCreateMeetings:
              workspace.members[uid]?.leadershipRole == 'coLeader' &&
              workspace.members[uid]?.permissions['createMeetings'] == true,
          canManageMeetings:
              workspace.members[uid]?.leadershipRole == 'coLeader' &&
              workspace.members[uid]?.permissions['manageMeetings'] == true,
        ),
      );
      return;
    }

    if ((target == 'project_workspace' ||
            target == 'project_applications' ||
            target == 'task_board') &&
        projectId != null &&
        projectId.isNotEmpty) {
      final workspace = await _fetchWorkspaceIfAccessible(projectId);
      if (workspace == null) {
        _showUnavailableMessage('This project is no longer accessible.');
        return;
      }
      final uid = _auth.currentUser?.uid ?? '';
      final isLeader =
          workspace.createdByUserId == uid ||
          workspace.members[uid]?.leadershipRole == 'leader' ||
          workspace.members[uid]?.leadershipRole == 'coLeader';

      navigator.pushNamed(
        isLeader ? RouteNames.leaderWorkspace : RouteNames.developerWorkspace,
        arguments: isLeader
            ? LeaderWorkspaceRouteArguments(
                project: workspace,
                initialTab: target == 'project_applications' ? 1 : 0,
              )
            : workspace,
      );
      return;
    }

    if (target == 'project_details' &&
        projectId != null &&
        projectId.isNotEmpty) {
      navigator.push(DeepLinkService.projectRoute(projectId));
      return;
    }

    navigator.pushNamed(RouteNames.notifications);
  }

  Future<ProjectWorkspaceModel?> _fetchWorkspaceIfAccessible(
    String projectId,
  ) async {
    try {
      final doc = await _firestore.collection('projects').doc(projectId).get();
      if (!doc.exists || doc.data() == null) return null;
      return ProjectWorkspaceModel.fromMap({...doc.data()!, 'id': doc.id});
    } catch (_) {
      return null;
    }
  }

  void _showUnavailableMessage(String message) {
    final context = _navigatorKey.currentContext;
    if (context == null) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}
