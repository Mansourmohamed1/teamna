import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:t2mna/core/constants/firebase_constants.dart';
import 'package:t2mna/features/profile/data/models/user_profile_model.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_task_model.dart';

abstract class WorkspaceOverviewRemoteDataSource {
  Stream<ProjectWorkspaceModel?> watchProject(String projectId);
  Stream<List<WorkspaceTaskModel>> watchProjectTasks(String projectId);
  Stream<int> watchPendingApplicationsCount(String projectId);
  Future<Map<String, UserProfileModel>> getMemberProfiles(List<String> userIds);
}

class WorkspaceOverviewRemoteDataSourceImpl
    implements WorkspaceOverviewRemoteDataSource {
  final FirebaseFirestore _firestore;

  WorkspaceOverviewRemoteDataSourceImpl({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Stream<ProjectWorkspaceModel?> watchProject(String projectId) {
    return Stream<ProjectWorkspaceModel?>.multi((controller) {
      final projectRef = _firestore.collection('projects').doc(projectId);

      bool isCancelled = false;
      bool projectLoaded = false;
      bool membersLoaded = false;
      bool rolesLoaded = false;

      Map<String, dynamic>? projectData;
      Map<String, dynamic> members = <String, dynamic>{};
      Map<String, dynamic> requiredRoles = <String, dynamic>{};

      void emitIfReady() {
        if (isCancelled) return;
        if (!projectLoaded) return;

        if (projectData == null) {
          controller.add(null);
          return;
        }

        if (!membersLoaded || !rolesLoaded) return;

        controller.add(
          ProjectWorkspaceModel.fromMap({
            ...projectData!,
            'id': projectId,
            'members': members,
            'requiredRoles': requiredRoles,
          }),
        );
      }

      final subscriptions = <StreamSubscription<dynamic>>[
        projectRef.snapshots().listen((doc) {
          if (isCancelled) return;
          projectLoaded = true;
          projectData = doc.exists ? doc.data() : null;
          emitIfReady();
        }, onError: controller.addError),
        projectRef.collection('members').snapshots().listen((snapshot) {
          if (isCancelled) return;
          members = {
            for (final memberDoc in snapshot.docs)
              memberDoc.id: {
                ...memberDoc.data(),
                'userId': memberDoc.data()['userId'] ?? memberDoc.id,
              },
          };
          membersLoaded = true;
          emitIfReady();
        }, onError: controller.addError),
        projectRef.collection('requiredRoles').snapshots().listen((snapshot) {
          if (isCancelled) return;
          requiredRoles = {
            for (final roleDoc in snapshot.docs) roleDoc.id: roleDoc.data(),
          };
          rolesLoaded = true;
          emitIfReady();
        }, onError: controller.addError),
      ];

      controller.onCancel = () async {
        isCancelled = true;
        for (final subscription in subscriptions) {
          await subscription.cancel();
        }
      };
    });
  }

  @override
  Stream<List<WorkspaceTaskModel>> watchProjectTasks(String projectId) {
    return _firestore
        .collection('projects')
        .doc(projectId)
        .collection('tasks')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (doc) => WorkspaceTaskModel.fromFirestore(doc.id, doc.data()),
              )
              .toList(),
        );
  }

  @override
  Stream<int> watchPendingApplicationsCount(String projectId) {
    return _firestore
        .collection('applications')
        .where('projectId', isEqualTo: projectId)
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  @override
  Future<Map<String, UserProfileModel>> getMemberProfiles(
    List<String> userIds,
  ) async {
    final cleanIds = userIds
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();

    if (cleanIds.isEmpty) return const {};

    final result = <String, UserProfileModel>{};

    // Batch Firestore documentId queries in chunks of 10 to avoid N+1 reads.
    const chunkSize = 10;
    for (var i = 0; i < cleanIds.length; i += chunkSize) {
      final end = (i + chunkSize < cleanIds.length)
          ? i + chunkSize
          : cleanIds.length;
      final chunk = cleanIds.sublist(i, end);

      final snapshot = await _firestore
          .collection(FirebaseConstants.usersCollection)
          .where(FieldPath.documentId, whereIn: chunk)
          .get();

      for (final doc in snapshot.docs) {
        result[doc.id] = UserProfileModel.fromJson(doc.data());
      }
    }

    return result;
  }
}
