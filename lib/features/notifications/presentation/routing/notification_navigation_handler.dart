import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:t2mna/core/routes/routes_name.dart';
import 'package:t2mna/features/Explore/presentation/pages/project_details_screen.dart';
import 'package:t2mna/features/home/presentation/views/application_details_screen.dart';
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

  Future<void> handleNotificationTap(AppNotificationEntity notification) async {
    if (!notification.isRead && notification.id.isNotEmpty) {
      await _markNotificationRead(notification.id);
    }

    await _navigateByTarget(
      target: notification.navigationTarget ?? '',
      projectId: notification.projectId,
      applicationId: notification.applicationId,
    );
  }

  Future<void> handlePushPayload(Map<String, dynamic> payload) async {
    final notificationId = payload['notificationId']?.toString().trim() ?? '';
    if (notificationId.isNotEmpty) {
      try {
        await _markNotificationRead(notificationId);
      } catch (_) {}
    }

    await _navigateByTarget(
      target: payload['navigationTarget']?.toString().trim() ?? '',
      projectId: payload['projectId']?.toString().trim(),
      applicationId: payload['applicationId']?.toString().trim(),
    );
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

    if ((target == 'project_workspace' || target == 'task_board') &&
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
        arguments: workspace,
      );
      return;
    }

    if (target == 'project_details' &&
        projectId != null &&
        projectId.isNotEmpty) {
      navigator.push(
        MaterialPageRoute(
          builder: (_) => ExploreProjectDetailsLoader(projectId: projectId),
        ),
      );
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
