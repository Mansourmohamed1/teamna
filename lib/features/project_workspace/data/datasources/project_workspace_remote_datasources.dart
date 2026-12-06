import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';


class ProjectWorkspaceRemoteDatasources {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<List<ProjectWorkspaceModel>> getMyProjects(String userId) async {
  final memberships = await _firestore
      .collectionGroup('members')
      .where('userId', isEqualTo: userId)
      .get();

  final projectIds = memberships.docs
      .map((doc) => doc.reference.parent.parent!.id)
      .toSet();

  final createdProjects = await _firestore
      .collection('projects')
      .where('createdByUserId', isEqualTo: userId)
      .get();

  projectIds.addAll(
    createdProjects.docs.map((doc) => doc.id),
  );

  if (projectIds.isEmpty) {
    return [];
  }

  final projectsSnapshot = await _firestore
      .collection('projects')
      .where(
        FieldPath.documentId,
        whereIn: projectIds.toList(),
      )
      .get();

  final projects = await Future.wait(
    projectsSnapshot.docs.map((doc) async {
      final membersSnapshot = await doc.reference
          .collection('members')
          .get();

      final rolesSnapshot = await doc.reference
          .collection('requiredRoles')
          .get();

      final members = {
        for (final memberDoc in membersSnapshot.docs)
          memberDoc.id: {
            ...memberDoc.data(),
            'userId': memberDoc.data()['userId'] ?? memberDoc.id,
          },
      };

      final requiredRoles = {
        for (final roleDoc in rolesSnapshot.docs)
          roleDoc.id: roleDoc.data(),
      };

      return ProjectWorkspaceModel.fromMap({
        ...doc.data(),
        'id': doc.id,
        'members': members,
        'requiredRoles': requiredRoles,
      });
    }),
  );

  return projects;
}
}
