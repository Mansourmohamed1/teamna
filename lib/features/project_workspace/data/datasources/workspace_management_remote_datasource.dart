import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:t2mna/core/di/injection.dart';
import 'package:t2mna/features/notifications/data/services/notification_outbox_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:t2mna/features/leader_workspace/data/models/applicant_model.dart';
import 'package:t2mna/features/profile/data/models/user_profile_model.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_handoff.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_member.dart';

abstract class WorkspaceManagementRemoteDataSource {
  Stream<List<ProjectMemberProfile>> watchMembers(String projectId);
  Stream<List<ProjectApplicationModel>> watchApplications(String projectId);
  Stream<List<WorkspaceHandoff>> watchHandoffs(String projectId);
  Future<void> updateProject(
    String projectId,
    Map<String, dynamic> changes, {
    String? actorId,
  });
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

  static const Set<String> _allowedProjectUpdateKeys = {
    'projectName',
    'problemStatement',
    'domainId',
    'projectUrl',
    'status',
    'techStack',
    'commitment',
    'commitment.weeklyHours',
    'commitment.durationWeeks',
    'commitment.requireExitHandoff',
    'commitment.term',
    'commitment.durationType',
  };

  Future<DocumentReference<Map<String, dynamic>>?> _findMatchingRoleRef(
    DocumentReference<Map<String, dynamic>> projectRef,
    String roleTitle,
  ) async {
    final normalized = roleTitle.trim().toLowerCase();
    if (normalized.isEmpty) return null;
    final rolesCol = projectRef.collection('requiredRoles');
    final slug = normalized.replaceAll(RegExp(r'[^a-z0-9]+'), '_');
    if (slug.isNotEmpty) {
      final direct = await rolesCol.doc(slug).get();
      if (direct.exists) return direct.reference;
    }
    final allRoles = await rolesCol.get();
    for (final doc in allRoles.docs) {
      final data = doc.data();
      final candidate =
          (data['title'] ??
                  data['roleName'] ??
                  data['role'] ??
                  data['name'] ??
                  '')
              .toString()
              .trim()
              .toLowerCase();
      if (candidate == normalized) return doc.reference;
    }
    return null;
  }

  @override
  Future<void> updateProject(
    String projectId,
    Map<String, dynamic> changes, {
    String? actorId,
  }) async {
    final resolvedActorId =
        (actorId ?? FirebaseAuth.instance.currentUser?.uid ?? '').trim();
    if (resolvedActorId.isEmpty) {
      throw Exception('Sign in to update project settings.');
    }
    if (changes.isEmpty) return;

    final sanitizedChanges = <String, dynamic>{};
    for (final entry in changes.entries) {
      if (!_allowedProjectUpdateKeys.contains(entry.key)) {
        throw Exception('Unsupported project setting field: ${entry.key}.');
      }
      sanitizedChanges[entry.key] = entry.value;
    }

    final projectRef = _project(projectId);
    final actorMemberRef = projectRef
        .collection('members')
        .doc(resolvedActorId);

    await _firestore.runTransaction((transaction) async {
      final projectSnap = await transaction.get(projectRef);
      if (!projectSnap.exists || projectSnap.data() == null) {
        throw Exception('Project not found.');
      }
      final projectData = projectSnap.data()!;
      final isPrimaryLeader =
          (projectData['createdByUserId'] ?? '').toString() == resolvedActorId;

      if (!isPrimaryLeader) {
        final memberSnap = await transaction.get(actorMemberRef);
        final memberData = memberSnap.data();
        final leadershipRole = (memberData?['leadershipRole'] ?? '').toString();
        final permissions = Map<String, dynamic>.from(
          memberData?['permissions'] ?? const <String, dynamic>{},
        );
        final canEdit =
            memberSnap.exists &&
            leadershipRole == 'coLeader' &&
            permissions['editProject'] == true;
        if (!canEdit) {
          throw Exception(
            'You do not have permission to edit project settings.',
          );
        }
        final requestedStatus = sanitizedChanges['status']?.toString();
        final currentStatus = (projectData['status'] ?? '').toString();
        if (requestedStatus == 'archived' ||
            (sanitizedChanges.containsKey('status') &&
                currentStatus == 'archived')) {
          throw Exception(
            'Only the primary leader can archive or restore this project.',
          );
        }
      }

      transaction.update(projectRef, {
        ...sanitizedChanges,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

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

    if (getIt.isRegistered<NotificationOutboxService>()) {
      unawaited(
        getIt<NotificationOutboxService>().enqueueAndFlush(
          eventId:
              'member_role_${projectId}_${memberId}_${DateTime.now().millisecondsSinceEpoch}',
          endpoint: '/events/member-changed',
          payload: {'projectId': projectId, 'targetUid': memberId},
        ),
      );
    }
  }

  @override
  Future<void> removeMember({
    required String projectId,
    required String actorId,
    required String memberId,
  }) async {
    final project = _project(projectId);
    final member = project.collection('members').doc(memberId);
    final existingMember = await member.get();
    final roleTitle = (existingMember.data()?['role'] ?? '').toString();
    final roleRef = await _findMatchingRoleRef(project, roleTitle);

    await _firestore.runTransaction((transaction) async {
      final projectSnapshot = await transaction.get(project);
      if (!projectSnapshot.exists ||
          projectSnapshot.data()?['createdByUserId'] != actorId) {
        throw Exception('Only the primary leader can remove a member.');
      }
      if (actorId == memberId) {
        throw Exception('Transfer leadership before leaving the project.');
      }
      final memberSnapshot = await transaction.get(member);
      if (!memberSnapshot.exists) {
        throw Exception('Project member not found.');
      }
      final roleSnapshot = roleRef != null
          ? await transaction.get(roleRef)
          : null;

      transaction.delete(member);

      final projectData = projectSnapshot.data()!;
      final currentActive =
          (projectData['activeMembers'] as num?)?.toInt() ?? 1;
      final projectUpdates = <String, dynamic>{
        'activeMembers': currentActive > 1 ? currentActive - 1 : 1,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (roleSnapshot != null && roleSnapshot.exists) {
        final roleData = roleSnapshot.data()!;
        final filled = (roleData['filledSeats'] as num?)?.toInt() ?? 0;
        final total = (roleData['totalSeats'] as num?)?.toInt() ?? 0;
        if (filled > 0) {
          final nextFilled = filled - 1;
          transaction.update(roleSnapshot.reference, {
            'filledSeats': nextFilled,
            'filled': total > 0 ? nextFilled >= total : false,
          });
          final openSeats =
              (projectData['totalOpenSeats'] as num?)?.toInt() ?? 0;
          projectUpdates['totalOpenSeats'] = openSeats + 1;
        }
      }

      transaction.update(project, projectUpdates);
    });

    if (getIt.isRegistered<NotificationOutboxService>()) {
      unawaited(
        getIt<NotificationOutboxService>().enqueueAndFlush(
          eventId:
              'member_removed_${projectId}_${memberId}_${DateTime.now().millisecondsSinceEpoch}',
          endpoint: '/events/member-removed',
          payload: {'projectId': projectId, 'targetUid': memberId},
        ),
      );
    }
  }

  @override
  Future<String> createHandoff(WorkspaceHandoff handoff) async {
    final title = handoff.title.trim();
    final description = handoff.description.trim();
    final initiatorId = handoff.initiatorId.trim();
    final receiverId = handoff.receiverId.trim();
    if (title.isEmpty || description.isEmpty) {
      throw Exception('Handoff title and context are required.');
    }
    if (initiatorId.isEmpty ||
        receiverId.isEmpty ||
        initiatorId == receiverId) {
      throw Exception(
        'Select a valid project member as the handoff recipient.',
      );
    }

    final projectRef = _project(handoff.projectId);
    if (handoff.type == WorkspaceHandoffType.leaveProject) {
      final existingLeaves = await projectRef
          .collection('handoffs')
          .where('initiatorId', isEqualTo: initiatorId)
          .where('type', isEqualTo: WorkspaceHandoffType.leaveProject.name)
          .get();
      final hasOpenLeave = existingLeaves.docs.any((doc) {
        final st = (doc.data()['status'] ?? '').toString();
        return st == WorkspaceHandoffStatus.pending.name ||
            st == WorkspaceHandoffStatus.accepted.name;
      });
      if (hasOpenLeave) {
        throw Exception('You already have an active leave request.');
      }
    }

    final ref = projectRef.collection('handoffs').doc();
    final initiatorRef = projectRef.collection('members').doc(initiatorId);
    final receiverRef = projectRef.collection('members').doc(receiverId);

    await _firestore.runTransaction((transaction) async {
      final projectSnap = await transaction.get(projectRef);
      if (!projectSnap.exists || projectSnap.data() == null) {
        throw Exception('Project not found.');
      }
      final initiatorSnap = await transaction.get(initiatorRef);
      if (!initiatorSnap.exists) {
        throw Exception('Only active project members can create handoffs.');
      }
      final receiverSnap = await transaction.get(receiverRef);
      if (!receiverSnap.exists) {
        throw Exception(
          'The selected recipient is not an active project member.',
        );
      }
      final primaryLeaderId = (projectSnap.data()!['createdByUserId'] ?? '')
          .toString();
      if (handoff.type == WorkspaceHandoffType.leaveProject) {
        if (initiatorId == primaryLeaderId) {
          throw Exception(
            'Transfer leadership before submitting a leave request.',
          );
        }
        if (receiverId != primaryLeaderId) {
          throw Exception(
            'Leave project handoffs must be addressed to the primary leader.',
          );
        }
      }
      transaction.set(ref, handoff.toCreateMap());
    });
    if (getIt.isRegistered<NotificationOutboxService>()) {
      unawaited(
        getIt<NotificationOutboxService>().enqueueAndFlush(
          eventId: 'handoff_created_${ref.id}',
          endpoint: '/events/handoff-created',
          payload: {'projectId': handoff.projectId, 'handoffId': ref.id},
        ),
      );
    }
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

    if (getIt.isRegistered<NotificationOutboxService>()) {
      unawaited(
        getIt<NotificationOutboxService>().enqueueAndFlush(
          eventId: 'handoff_status_${handoffId}_${status.name}',
          endpoint: '/events/handoff-updated',
          payload: {'projectId': projectId, 'handoffId': handoffId},
        ),
      );
    }
  }

  @override
  Future<void> completeLeave({
    required String projectId,
    required String handoffId,
    required String actorId,
  }) async {
    final project = _project(projectId);
    final handoff = project.collection('handoffs').doc(handoffId);
    final initialHandoffSnap = await handoff.get();
    final initialInitiatorId = (initialHandoffSnap.data()?['initiatorId'] ?? '')
        .toString();

    final assignedTasksSnap = initialInitiatorId.isNotEmpty
        ? await project
              .collection('tasks')
              .where('assigneeId', isEqualTo: initialInitiatorId)
              .get()
        : null;
    final initialMemberSnap = initialInitiatorId.isNotEmpty
        ? await project.collection('members').doc(initialInitiatorId).get()
        : null;
    final memberRoleTitle = (initialMemberSnap?.data()?['role'] ?? '')
        .toString();
    final roleRef = await _findMatchingRoleRef(project, memberRoleTitle);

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

      final memberRef = project.collection('members').doc(initiatorId);
      final memberSnapshot = await transaction.get(memberRef);
      if (!memberSnapshot.exists) {
        throw Exception('Member has already left the project.');
      }
      final roleSnapshot = roleRef != null
          ? await transaction.get(roleRef)
          : null;

      final taskIdsToVerify = <String>{
        ...List<String>.from(data['relatedTaskIds'] ?? const []),
        if (assignedTasksSnap != null && initiatorId == initialInitiatorId)
          ...assignedTasksSnap.docs.map((d) => d.id),
      };
      for (final taskId in taskIdsToVerify) {
        final task = await transaction.get(
          project.collection('tasks').doc(taskId),
        );
        if (task.exists &&
            task.data()?['archivedAt'] == null &&
            task.data()?['assigneeId'] == initiatorId &&
            task.data()?['status'] != 'done') {
          throw Exception(
            'Reassign unfinished tasks before completing this exit.',
          );
        }
      }

      transaction.delete(memberRef);
      transaction.update(handoff, {
        'status': WorkspaceHandoffStatus.completed.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      final projectData = projectSnapshot.data()!;
      final currentActive =
          (projectData['activeMembers'] as num?)?.toInt() ?? 1;
      final projectUpdates = <String, dynamic>{
        'activeMembers': currentActive > 1 ? currentActive - 1 : 1,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (roleSnapshot != null && roleSnapshot.exists) {
        final roleData = roleSnapshot.data()!;
        final filled = (roleData['filledSeats'] as num?)?.toInt() ?? 0;
        final total = (roleData['totalSeats'] as num?)?.toInt() ?? 0;
        if (filled > 0) {
          final nextFilled = filled - 1;
          transaction.update(roleSnapshot.reference, {
            'filledSeats': nextFilled,
            'filled': total > 0 ? nextFilled >= total : false,
          });
          final openSeats =
              (projectData['totalOpenSeats'] as num?)?.toInt() ?? 0;
          projectUpdates['totalOpenSeats'] = openSeats + 1;
        }
      }

      transaction.update(project, projectUpdates);
    });
  }
}
