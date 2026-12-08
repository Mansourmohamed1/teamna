
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';

class ProjectWorkspaceRemoteDatasources {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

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

          final projectData =
              data['project'] as Map<String, dynamic>?;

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

        controller.add(projects);
      }

      Future<void> syncProjectListeners(Set<String> newIds) async {
        if (newIds.length == currentProjectIds.length &&
            newIds.containsAll(currentProjectIds)) {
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

          final projectRef =
              _firestore.collection('projects').doc(projectId);

          projectCache[projectId] = {
            'projectLoaded': false,
            'membersLoaded': false,
            'rolesLoaded': false,
            'project': null,
            'members': <String, dynamic>{},
            'requiredRoles': <String, dynamic>{},
          };

          final subscriptions = <StreamSubscription<dynamic>>[];

          // Listen to project document changes.
          subscriptions.add(
            projectRef.snapshots().listen(
              (doc) {
                if (isCancelled) return;

                if (!doc.exists || doc.data() == null) {
                  projectCache.remove(projectId);
                  emitProjects();
                  return;
                }

                projectCache[projectId]!['project'] = doc.data();
                projectCache[projectId]!['projectLoaded'] = true;
                emitProjects();
              },
              onError: controller.addError,
            ),
          );

          // Listen to members subcollection changes.
          subscriptions.add(
            projectRef.collection('members').snapshots().listen(
              (snapshot) {
                if (isCancelled) return;

                final members = {
                  for (final memberDoc in snapshot.docs)
                    memberDoc.id: {
                      ...memberDoc.data(),
                      'userId':
                          memberDoc.data()['userId'] ?? memberDoc.id,
                    },
                };

                projectCache[projectId]!['members'] = members;
                projectCache[projectId]!['membersLoaded'] = true;
                emitProjects();
              },
              onError: controller.addError,
            ),
          );

          // Listen to requiredRoles subcollection changes.
          subscriptions.add(
            projectRef.collection('requiredRoles').snapshots().listen(
              (snapshot) {
                if (isCancelled) return;

                final roles = {
                  for (final roleDoc in snapshot.docs)
                    roleDoc.id: roleDoc.data(),
                };

                projectCache[projectId]!['requiredRoles'] = roles;
                projectCache[projectId]!['rolesLoaded'] = true;
                emitProjects();
              },
              onError: controller.addError,
            ),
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

        projectIds.addAll(
          createdProjectsSnapshot!.docs.map((doc) => doc.id),
        );

        await syncProjectListeners(projectIds);
      }

      // Listen to all memberships belonging to this user.
      querySubscriptions.add(
        _firestore
            .collectionGroup('members')
            .where('userId', isEqualTo: userId)
            .snapshots()
            .listen(
          (snapshot) {
            membershipsSnapshot = snapshot;
            updateProjectIds();
          },
          onError: controller.addError,
        ),
      );

      // Listen to projects created by this user.
      querySubscriptions.add(
        _firestore
            .collection('projects')
            .where('createdByUserId', isEqualTo: userId)
            .snapshots()
            .listen(
          (snapshot) {
            createdProjectsSnapshot = snapshot;
            updateProjectIds();
          },
          onError: controller.addError,
        ),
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
