import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:t2mna/core/constants/firebase_constants.dart';
import 'package:t2mna/features/profile/data/models/user_profile_model.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';

class WorkspaceProjectTaskStats {
  const WorkspaceProjectTaskStats({
    required this.totalActiveTasks,
    required this.completedTasks,
  });

  final int totalActiveTasks;
  final int completedTasks;

  double get progress =>
      totalActiveTasks > 0 ? completedTasks / totalActiveTasks : 0.0;
}

class ProjectWorkspaceRemoteDatasources {
  ProjectWorkspaceRemoteDatasources({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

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

  Future<Map<String, WorkspaceProjectTaskStats>> getProjectsTaskStats(
    List<String> projectIds,
  ) async {
    final cleanIds = projectIds
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();
    if (cleanIds.isEmpty) return const {};

    final entries = await Future.wait(
      cleanIds.map((projectId) async {
        try {
          final tasksRef = _firestore
              .collection('projects')
              .doc(projectId)
              .collection('tasks');
          final results = await Future.wait([
            tasksRef.where('archivedAt', isNull: true).count().get(),
            tasksRef
                .where('archivedAt', isNull: true)
                .where('status', isEqualTo: 'done')
                .count()
                .get(),
          ]);
          return MapEntry(
            projectId,
            WorkspaceProjectTaskStats(
              totalActiveTasks: results[0].count ?? 0,
              completedTasks: results[1].count ?? 0,
            ),
          );
        } catch (_) {
          return null;
        }
      }),
    );

    return {
      for (final entry in entries)
        if (entry != null) entry.key: entry.value,
    };
  }

  Stream<List<ProjectWorkspaceModel>> watchMyProjects(String userId) {
    return Stream<List<ProjectWorkspaceModel>>.multi((controller) {
      final querySubscriptions = <StreamSubscription<dynamic>>[];
      final projectSubscriptions =
          <String, List<StreamSubscription<dynamic>>>{};

      final projectCache = <String, Map<String, dynamic>>{};

      Set<String> currentProjectIds = {};
      QuerySnapshot<Map<String, dynamic>>? membershipsSnapshot;
      QuerySnapshot<Map<String, dynamic>>? createdProjectsSnapshot;

      bool isCancelled = false;

      void emitProjects() {
        if (isCancelled) return;

        final projects = <ProjectWorkspaceModel>[];

        for (final projectId in currentProjectIds) {
          final data = projectCache[projectId];
          if (data == null) continue;

          if (data['projectLoaded'] != true ||
              data['membersLoaded'] != true ||
              data['rolesLoaded'] != true) {
            continue;
          }

          final projectData = data['project'] as Map<String, dynamic>?;

          if (projectData == null) continue;

          projects.add(
            ProjectWorkspaceModel.fromMap({
              ...projectData,
              'id': projectId,
              'members': data['members'],
              'requiredRoles': data['requiredRoles'],
            }),
          );
        }

        if (currentProjectIds.isNotEmpty && projects.isEmpty) {
          final anyStillHydrating = currentProjectIds.any((id) {
            final data = projectCache[id];
            return data == null ||
                data['projectLoaded'] != true ||
                data['membersLoaded'] != true ||
                data['rolesLoaded'] != true;
          });
          if (anyStillHydrating) {
            return;
          }
        }

        controller.add(projects);
      }

      bool hasEmittedInitialSnapshot = false;
      Future<void> syncProjectListeners(Set<String> newIds) async {
        if (newIds.length == currentProjectIds.length &&
            newIds.containsAll(currentProjectIds)) {
          if (!hasEmittedInitialSnapshot) {
            hasEmittedInitialSnapshot = true;
            emitProjects();
          }
          return;
        }
        for (final subscriptions in projectSubscriptions.values) {
          for (final subscription in subscriptions) {
            await subscription.cancel();
          }
        }

        projectSubscriptions.clear();
        projectCache.clear();
        currentProjectIds = newIds;

        if (currentProjectIds.isEmpty) {
          emitProjects();
          return;
        }

        for (final projectId in currentProjectIds) {
          if (isCancelled) return;

          final projectRef = _firestore.collection('projects').doc(projectId);

          projectCache[projectId] = {
            'projectLoaded': false,
            'membersLoaded': false,
            'rolesLoaded': false,
            'project': null,
            'members': <String, dynamic>{},
            'requiredRoles': <String, dynamic>{},
          };

          final subscriptions = <StreamSubscription<dynamic>>[];

          subscriptions.add(
            projectRef.snapshots().listen((doc) {
              if (isCancelled) return;

              if (!doc.exists || doc.data() == null) {
                projectCache.remove(projectId);
                emitProjects();
                return;
              }

              projectCache[projectId]!['project'] = doc.data();
              projectCache[projectId]!['projectLoaded'] = true;
              emitProjects();
            }, onError: controller.addError),
          );

          subscriptions.add(
            projectRef.collection('members').snapshots().listen((snapshot) {
              if (isCancelled) return;

              final members = {
                for (final memberDoc in snapshot.docs)
                  memberDoc.id: {
                    ...memberDoc.data(),
                    'userId': memberDoc.data()['userId'] ?? memberDoc.id,
                  },
              };

              projectCache[projectId]!['members'] = members;
              projectCache[projectId]!['membersLoaded'] = true;
              emitProjects();
            }, onError: controller.addError),
          );

          subscriptions.add(
            projectRef.collection('requiredRoles').snapshots().listen((
              snapshot,
            ) {
              if (isCancelled) return;

              final roles = {
                for (final roleDoc in snapshot.docs) roleDoc.id: roleDoc.data(),
              };

              projectCache[projectId]!['requiredRoles'] = roles;
              projectCache[projectId]!['rolesLoaded'] = true;
              emitProjects();
            }, onError: controller.addError),
          );

          projectSubscriptions[projectId] = subscriptions;
        }
      }

      Future<void> updateProjectIds() async {
        if (membershipsSnapshot == null ||
            createdProjectsSnapshot == null ||
            isCancelled) {
          return;
        }

        final projectIds = <String>{};

        for (final memberDoc in membershipsSnapshot!.docs) {
          final projectId = memberDoc.reference.parent.parent?.id;
          if (projectId != null) {
            projectIds.add(projectId);
          }
        }

        projectIds.addAll(createdProjectsSnapshot!.docs.map((doc) => doc.id));

        await syncProjectListeners(projectIds);
      }

      querySubscriptions.add(
        _firestore
            .collectionGroup('members')
            .where('userId', isEqualTo: userId)
            .snapshots()
            .listen((snapshot) {
              membershipsSnapshot = snapshot;
              updateProjectIds();
            }, onError: controller.addError),
      );

      querySubscriptions.add(
        _firestore
            .collection('projects')
            .where('createdByUserId', isEqualTo: userId)
            .snapshots()
            .listen((snapshot) {
              createdProjectsSnapshot = snapshot;
              updateProjectIds();
            }, onError: controller.addError),
      );

      controller.onCancel = () async {
        isCancelled = true;

        for (final subscription in querySubscriptions) {
          await subscription.cancel();
        }

        for (final subscriptions in projectSubscriptions.values) {
          for (final subscription in subscriptions) {
            await subscription.cancel();
          }
        }

        projectSubscriptions.clear();
        projectCache.clear();
      };
    });
  }
}
