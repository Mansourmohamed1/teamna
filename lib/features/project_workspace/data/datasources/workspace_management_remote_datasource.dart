import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:t2mna/features/leader_workspace/data/models/applicant_model.dart';
import 'package:t2mna/features/profile/data/models/user_profile_model.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_handoff.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_member.dart';

abstract class WorkspaceManagementRemoteDataSource {
  Stream<List<ProjectMemberProfile>> watchMembers(String projectId);
  Stream<List<ProjectApplicationModel>> watchApplications(String projectId);
  Stream<List<WorkspaceHandoff>> watchHandoffs(String projectId);
  Future<void> updateProject(String projectId, Map<String, dynamic> changes);
  Future<void> updateMemberLeadership({
    required String projectId,
    required String actorId,
    required String memberId,
    required WorkspaceLeadershipRole leadershipRole,
    required Map<String, bool> permissions,
  });
  Future<void> removeMember({
    required String projectId,
    required String actorId,
    required String memberId,
  });
  Future<String> createHandoff(WorkspaceHandoff handoff);
  Future<void> respondToHandoff({
    required String projectId,
    required String handoffId,
    required String actorId,
    required WorkspaceHandoffStatus status,
    String? reason,
  });
  Future<void> completeLeave({
    required String projectId,
    required String handoffId,
    required String actorId,
  });
}

class WorkspaceManagementRemoteDataSourceImpl
    implements WorkspaceManagementRemoteDataSource {
  WorkspaceManagementRemoteDataSourceImpl({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;
  DocumentReference<Map<String, dynamic>> _project(String projectId) =>
      _firestore.collection('projects').doc(projectId);

  @override
  Stream<List<ProjectMemberProfile>> watchMembers(
    String projectId,
  ) => _project(projectId).collection('members').snapshots().asyncMap((
    snapshot,
  ) async {
    return Future.wait(
      snapshot.docs.map((member) async {
        UserProfileModel? profile;
        try {
          final user = await _firestore
              .collection('users')
              .doc(member.id)
              .get();
          if (user.exists && user.data() != null) {
            profile = UserProfileModel.fromJson(user.data()!);
          }
        } catch (_) {
          // The membership still has value when a user profile is unavailable.
        }
        return ProjectMemberProfile.fromFirestore(
          userId: member.id,
          membership: member.data(),
          profile: profile,
        );
      }),
    );
  });

  @override
  Stream<List<ProjectApplicationModel>> watchApplications(String projectId) =>
      _firestore
          .collection('applications')
          .where('projectId', isEqualTo: projectId)
          .snapshots()
          .map(
            (snapshot) => snapshot.docs
                .map(
                  (item) => ProjectApplicationModel.fromJson(
                    item.data(),
                    documentId: item.id,
                  ),
                )
                .toList(),
          );

  @override
  Stream<List<WorkspaceHandoff>> watchHandoffs(String projectId) =>
      _project(projectId)
          .collection('handoffs')
          .orderBy('updatedAt', descending: true)
          .snapshots()
          .map(
            (snapshot) => snapshot.docs
                .map(
                  (item) =>
                      WorkspaceHandoff.fromFirestore(item.id, item.data()),
                )
                .toList(),
          );

  @override
  Future<void> updateProject(String projectId, Map<String, dynamic> changes) =>
      _project(projectId)
          .update({...changes, 'updatedAt': FieldValue.serverTimestamp()});

  @override
  Future<void> updateMemberLeadership({
    required String projectId,
    required String actorId,
    required String memberId,
    required WorkspaceLeadershipRole leadershipRole,
    required Map<String, bool> permissions,
  }) async {
    final project = _project(projectId);
    final member = project.collection('members').doc(memberId);
    await _firestore.runTransaction((transaction) async {
      final projectSnapshot = await transaction.get(project);
      if (!projectSnapshot.exists ||
          projectSnapshot.data()?['createdByUserId'] != actorId) {
        throw Exception('Only the primary leader can change co-leader access.');
      }
      final memberSnapshot = await transaction.get(member);
      if (!memberSnapshot.exists) throw Exception('Project member not found.');
      if (memberId == actorId &&
          leadershipRole != WorkspaceLeadershipRole.leader) {
        throw Exception(
          'The primary leader cannot remove their own leadership.',
        );
      }
      transaction.update(member, {
        'leadershipRole': leadershipRole.name,
        'permissions': permissions,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  @override
  Future<void> removeMember({
    required String projectId,
    required String actorId,
    required String memberId,
  }) async {
    final project = _project(projectId);
    final member = project.collection('members').doc(memberId);
    await _firestore.runTransaction((transaction) async {
      final projectSnapshot = await transaction.get(project);
      if (!projectSnapshot.exists ||
          projectSnapshot.data()?['createdByUserId'] != actorId) {
        throw Exception('Only the primary leader can remove a member.');
      }
      if (actorId == memberId)
        throw Exception('Transfer leadership before leaving the project.');
      transaction.delete(member);
    });
  }

  @override
  Future<String> createHandoff(WorkspaceHandoff handoff) async {
    final ref = _project(handoff.projectId).collection('handoffs').doc();
    await ref.set(handoff.toCreateMap());
    return ref.id;
  }

  @override
  Future<void> respondToHandoff({
    required String projectId,
    required String handoffId,
    required String actorId,
    required WorkspaceHandoffStatus status,
    String? reason,
  }) async {
    if (!{
      WorkspaceHandoffStatus.accepted,
      WorkspaceHandoffStatus.rejected,
      WorkspaceHandoffStatus.cancelled,
    }.contains(status)) {
      throw ArgumentError.value(status, 'status', 'Invalid handoff response');
    }
    final ref = _project(projectId).collection('handoffs').doc(handoffId);
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);
      if (!snapshot.exists) throw Exception('Handoff not found.');
      final data = snapshot.data()!;
      if (data['status'] != WorkspaceHandoffStatus.pending.name) {
        throw Exception('This handoff has already been resolved.');
      }
      final initiator = data['initiatorId']?.toString();
      final receiver = data['receiverId']?.toString();
      final permitted = status == WorkspaceHandoffStatus.cancelled
          ? initiator == actorId
          : receiver == actorId;
      if (!permitted) throw Exception('You cannot update this handoff.');
      transaction.update(ref, {
        'status': status.name,
        'reason': reason?.trim(),
        'respondedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  @override
  Future<void> completeLeave({
    required String projectId,
    required String handoffId,
    required String actorId,
  }) async {
    final project = _project(projectId);
    final handoff = project.collection('handoffs').doc(handoffId);
    await _firestore.runTransaction((transaction) async {
      final projectSnapshot = await transaction.get(project);
      final handoffSnapshot = await transaction.get(handoff);
      if (!projectSnapshot.exists ||
          projectSnapshot.data()?['createdByUserId'] != actorId) {
        throw Exception('Only the primary leader can complete a member exit.');
      }
      if (!handoffSnapshot.exists) throw Exception('Handoff not found.');
      final data = handoffSnapshot.data()!;
      if (data['type'] != WorkspaceHandoffType.leaveProject.name ||
          data['status'] != WorkspaceHandoffStatus.accepted.name) {
        throw Exception('Accept the leave handoff before completing the exit.');
      }
      final initiatorId = data['initiatorId']?.toString() ?? '';
      if (initiatorId.isEmpty || initiatorId == actorId) {
        throw Exception(
          'The primary leader must transfer leadership before leaving.',
        );
      }
      final relatedTaskIds = List<String>.from(
        data['relatedTaskIds'] ?? const [],
      );
      for (final taskId in relatedTaskIds) {
        final task = await transaction.get(
          project.collection('tasks').doc(taskId),
        );
        if (task.exists &&
            task.data()?['assigneeId'] == initiatorId &&
            task.data()?['status'] != 'done') {
          throw Exception(
            'Reassign unfinished tasks before completing this exit.',
          );
        }
      }
      transaction.delete(project.collection('members').doc(initiatorId));
      transaction.update(handoff, {
        'status': WorkspaceHandoffStatus.completed.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
