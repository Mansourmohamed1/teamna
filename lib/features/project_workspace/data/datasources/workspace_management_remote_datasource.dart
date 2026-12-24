import 'dart:async';

import 'package:t2mna/core/constants/app_links.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:t2mna/core/di/injection.dart';
import 'package:t2mna/features/notifications/data/services/notification_outbox_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:t2mna/features/leader_workspace/data/models/applicant_model.dart';
import 'package:t2mna/features/profile/data/models/user_profile_model.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_handoff.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_member.dart';
import 'package:t2mna/features/project_workspace/data/datasources/project_ownership_functions_client.dart';
import 'package:t2mna/features/project_workspace/data/datasources/project_member_functions_client.dart';
import 'package:t2mna/features/project_workspace/data/datasources/project_role_functions_client.dart';
import 'package:t2mna/features/project_workspace/data/datasources/project_invitation_functions_client.dart';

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
  Future<void> transferProjectOwnership({
    required String projectId,
    required String targetUid,
    required String idempotencyKey,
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
  Future<String> createProjectInvitation({
    required String projectId,
    required String actorId,
    String roleTitle = 'Member',
    String? roleId,
    String invitationType = 'general',
    int maxUses = 1,
    int expiresInDays = 7,
    required String idempotencyKey,
  });

  Future<void> revokeProjectInvitation({
    required String projectId,
    required String inviteId,
    required String actorId,
  });
  Future<void> acceptProjectInvitation({
    required String projectId,
    required String inviteId,
    required String actorId,
  });

  Future<void> upsertRequiredRole({
    required String projectId,
    required String actorId,
    String? roleId,
    required String title,
    required String subtitle,
    required String category,
    required int totalSeats,
    String? trackId,
    List<String> skills = const [],
    List<Map<String, dynamic>>? skillRequirements,
  });

  Future<void> deleteRequiredRole({
    required String projectId,
    required String actorId,
    required String roleId,
  });

  Future<void> addProjectTrack({
    required String projectId,
    required String actorId,
    required String trackId,
  });

  Future<void> removeProjectTrack({
    required String projectId,
    required String actorId,
    required String trackId,
  });
}

class WorkspaceManagementRemoteDataSourceImpl
    implements WorkspaceManagementRemoteDataSource {
  WorkspaceManagementRemoteDataSourceImpl({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    ProjectOwnershipFunctionsClient? ownershipClient,
    ProjectMemberFunctionsClient? memberClient,
    ProjectRoleFunctionsClient? roleClient,
    ProjectInvitationFunctionsClient? invitationClient,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance,
       _ownershipClient = ownershipClient ?? ProjectOwnershipFunctionsClient(),
       _memberClient = memberClient ?? ProjectMemberFunctionsClient(),
       _roleClient = roleClient ?? ProjectRoleFunctionsClient(),
       _invitationClient =
           invitationClient ?? ProjectInvitationFunctionsClient();

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final ProjectOwnershipFunctionsClient _ownershipClient;
  final ProjectMemberFunctionsClient _memberClient;
  final ProjectRoleFunctionsClient _roleClient;
  final ProjectInvitationFunctionsClient _invitationClient;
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
    'coverImage',
    'projectImage',
    'imageUrl',
    'status',
    'recruitmentStatus',
    'recruitmentOpensAt',
    'recruitmentDeadline',
    'allowFriendInvites',
    'techStack',
    'commitment',
    'commitment.weeklyHours',
    'commitment.durationWeeks',
    'commitment.requireExitHandoff',
    'commitment.term',
    'commitment.durationType',
  };

  static bool _hasPermissionOrLegacy(
    Map<String, dynamic> permissions,
    String permission,
    String legacyPermission,
  ) => permissions.containsKey(permission)
      ? permissions[permission] == true
      : permissions[legacyPermission] == true;

  static const Set<String> _recruitmentUpdateKeys = {
    'recruitmentStatus',
    'recruitmentOpensAt',
    'recruitmentDeadline',
    'applicationDeadline',
    'acceptingApplications',
    'allowFriendInvites',
  };

  Future<DocumentReference<Map<String, dynamic>>?> _findMatchingRoleRef(
    DocumentReference<Map<String, dynamic>> projectRef,
    String roleTitle, {
    String? roleId,
  }) async {
    final cleanRoleId = roleId?.trim() ?? '';
    if (cleanRoleId.isNotEmpty) {
      final byId = projectRef.collection('requiredRoles').doc(cleanRoleId);
      return (await byId.get()).exists ? byId : null;
    }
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
      final currentStatus = (projectData['status'] ?? 'published').toString();

      if (!isPrimaryLeader) {
        final memberSnap = await transaction.get(actorMemberRef);
        final memberData = memberSnap.data();
        final leadershipRole = (memberData?['leadershipRole'] ?? '').toString();
        final permissions = Map<String, dynamic>.from(
          memberData?['permissions'] ?? const <String, dynamic>{},
        );
        if (!memberSnap.exists || leadershipRole != 'coLeader') {
          throw Exception('You do not have permission to edit this project.');
        }
        final changedKeys = sanitizedChanges.keys.toSet();
        final changingStatus = changedKeys.contains('status');
        final changingRecruitment = changedKeys
            .intersection(_recruitmentUpdateKeys)
            .isNotEmpty;
        final generalKeys = changedKeys
            .difference(_recruitmentUpdateKeys)
            .difference({'status'});
        if (changingStatus) {
          throw Exception('Only the primary leader can change project status.');
        }
        if (generalKeys.isNotEmpty && permissions['editProject'] != true) {
          throw Exception(
            'You do not have permission to edit project details.',
          );
        }
        if (changingRecruitment &&
            !_hasPermissionOrLegacy(
              permissions,
              'manageRecruitment',
              'editProject',
            )) {
          throw Exception('You do not have permission to manage recruitment.');
        }
        final requestedStatus = sanitizedChanges['status']?.toString();
        if (requestedStatus == 'archived' ||
            (sanitizedChanges.containsKey('status') &&
                currentStatus == 'archived')) {
          throw Exception(
            'Only the primary leader can archive or restore this project.',
          );
        }
      }

      // Validate project status transitions
      if (sanitizedChanges.containsKey('status')) {
        final requestedStatus = sanitizedChanges['status']?.toString() ?? '';
        const validStatuses = {
          'draft',
          'published',
          'active',
          'completed',
          'archived',
        };
        if (!validStatuses.contains(requestedStatus)) {
          throw Exception('Invalid project status: $requestedStatus.');
        }
        if (currentStatus == 'completed' &&
            !{'completed', 'archived'}.contains(requestedStatus)) {
          throw Exception(
            'A completed project cannot return to an active lifecycle state.',
          );
        }
      }

      // Completion closes recruitment in the same project update. Existing
      // applications, tasks, meetings and memberships remain in history.
      if (sanitizedChanges['status'] == 'completed' ||
          sanitizedChanges['status'] == 'archived') {
        sanitizedChanges['recruitmentStatus'] = 'closed';
        sanitizedChanges['acceptingApplications'] = false;
      }

      // Validate recruitment status transitions independently of project status
      if (sanitizedChanges.containsKey('recruitmentStatus')) {
        final requestedRecruitment =
            sanitizedChanges['recruitmentStatus']?.toString() ?? '';
        const validRecruitment = {'open', 'paused', 'closed', 'reopened'};
        if (!validRecruitment.contains(requestedRecruitment)) {
          throw Exception('Invalid recruitment status: $requestedRecruitment.');
        }
        final effectiveStatus =
            sanitizedChanges['status']?.toString() ?? currentStatus;
        if ((effectiveStatus == 'archived' || effectiveStatus == 'completed') &&
            requestedRecruitment != 'closed') {
          throw Exception(
            'Completed or archived projects cannot open or pause recruitment.',
          );
        }
        // Keep the legacy application flag in sync for older clients and
        // Firestore rules that still validate both representations.
        sanitizedChanges['acceptingApplications'] =
            requestedRecruitment == 'open' ||
            requestedRecruitment == 'reopened';
      }

      // Validate recruitmentOpensAt < recruitmentDeadline
      final opensRaw = sanitizedChanges.containsKey('recruitmentOpensAt')
          ? sanitizedChanges['recruitmentOpensAt']
          : projectData['recruitmentOpensAt'];
      final deadlineRaw = sanitizedChanges.containsKey('recruitmentDeadline')
          ? sanitizedChanges['recruitmentDeadline']
          : projectData['recruitmentDeadline'];
      final opensAt = opensRaw is Timestamp ? opensRaw.toDate() : null;
      final deadlineAt = deadlineRaw is Timestamp ? deadlineRaw.toDate() : null;
      if (opensAt != null &&
          deadlineAt != null &&
          !opensAt.isBefore(deadlineAt)) {
        throw Exception(
          'Recruitment opening date must be before the closing deadline.',
        );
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
    final notificationEventId = await _firestore.runTransaction<String?>((
      transaction,
    ) async {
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
      final existing = memberSnapshot.data()!;
      final previousPermissions = existing['permissions'];
      if (existing['leadershipRole'] == leadershipRole.name &&
          previousPermissions is Map &&
          previousPermissions.length == permissions.length &&
          permissions.entries.every(
            (entry) => previousPermissions[entry.key] == entry.value,
          )) {
        final previousVersion =
            (existing['leadershipEventVersion'] as num?)?.toInt() ?? 0;
        return previousVersion > 0
            ? 'member_role_${projectId}_${memberId}_v$previousVersion'
            : null;
      }
      final nextVersion =
          ((existing['leadershipEventVersion'] as num?)?.toInt() ?? 0) + 1;
      transaction.update(member, {
        'leadershipRole': leadershipRole.name,
        'permissions': permissions,
        'leadershipEventVersion': nextVersion,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return 'member_role_${projectId}_${memberId}_v$nextVersion';
    });

    if (notificationEventId != null &&
        getIt.isRegistered<NotificationOutboxService>()) {
      await getIt<NotificationOutboxService>().enqueueAndFlush(
        eventId: notificationEventId,
        endpoint: '/events/member-changed',
        payload: {'projectId': projectId, 'targetUid': memberId},
      );
    }
  }

  @override
  Future<void> removeMember({
    required String projectId,
    required String actorId,
    required String memberId,
  }) async {
    // The trusted transaction validates the actor's persisted membership and
    // permission, changes the membership/seat counters atomically, and writes
    // the member notification in the same commit.
    await _memberClient.removeMember(projectId: projectId, memberUid: memberId);
  }

  @override
  Future<void> transferProjectOwnership({
    required String projectId,
    required String targetUid,
    required String idempotencyKey,
  }) => _ownershipClient.transferOwnership(
    projectId: projectId,
    targetUid: targetUid,
    idempotencyKey: idempotencyKey,
  );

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
    final roleRef = await _findMatchingRoleRef(
      project,
      memberRoleTitle,
      roleId: initialMemberSnap?.data()?['roleId']?.toString(),
    );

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

  @override
  Future<String> createProjectInvitation({
    required String projectId,
    required String actorId,
    String roleTitle = 'Member',
    String? roleId,
    String invitationType = 'general',
    int maxUses = 1,
    int expiresInDays = 7,
    required String idempotencyKey,
  }) async {
    final authenticatedUid = _auth.currentUser?.uid;
    if (authenticatedUid == null || authenticatedUid != actorId) {
      throw Exception('Sign in again before creating an invitation.');
    }
    if (maxUses < 1) throw Exception('maxUses must be at least 1.');
    if (expiresInDays < 1) {
      throw Exception('Expiration must be at least 1 day.');
    }
    final project = _project(projectId);
    String resolvedRoleTitle = roleTitle.trim().isEmpty
        ? 'Member'
        : roleTitle.trim();
    final cleanRoleId = roleId?.trim();
    DocumentReference<Map<String, dynamic>>? roleRef;
    if (invitationType == 'roleSpecific') {
      if (cleanRoleId == null || cleanRoleId.isEmpty) {
        throw Exception('Role-specific invitations require a valid roleId.');
      }
      roleRef = project.collection('requiredRoles').doc(cleanRoleId);
    }

    final cleanIdempotencyKey = idempotencyKey.trim();
    if (!RegExp(r'^[A-Za-z0-9_-]{16,128}$').hasMatch(cleanIdempotencyKey)) {
      throw ArgumentError.value(
        idempotencyKey,
        'idempotencyKey',
        'Must be a 16–128 character URL-safe key.',
      );
    }
    final inviteId = cleanIdempotencyKey;
    final inviteRef = project.collection('invitations').doc(inviteId);
    final expiresAt = Timestamp.fromDate(
      DateTime.now().toUtc().add(Duration(days: expiresInDays)),
    );
    await _firestore.runTransaction((transaction) async {
      final projectSnap = await transaction.get(project);
      if (!projectSnap.exists || projectSnap.data() == null) {
        throw Exception('Project not found.');
      }
      final projectData = projectSnap.data()!;
      final isPrimaryLeader =
          (projectData['createdByUserId'] ?? '').toString() == actorId;
      if (!isPrimaryLeader) {
        final memberRef = project.collection('members').doc(actorId);
        final memberSnap = await transaction.get(memberRef);
        final memberData = memberSnap.data();
        final permissions = Map<String, dynamic>.from(
          memberData?['permissions'] ?? const <String, dynamic>{},
        );
        final canInvite =
            memberSnap.exists &&
            (memberData?['leadershipRole'] ?? '').toString() == 'coLeader' &&
            _hasPermissionOrLegacy(
              permissions,
              'inviteMembers',
              'manageApplications',
            );
        if (!canInvite) {
          throw Exception('You do not have permission to invite members.');
        }
      }
      final status = (projectData['status'] ?? '').toString().toLowerCase();
      if (status == 'completed' ||
          status == 'archived' ||
          projectData['allowFriendInvites'] == false) {
        throw Exception('Friend invitations are disabled for this project.');
      }

      if (roleRef != null) {
        final roleSnap = await transaction.get(roleRef);
        if (!roleSnap.exists || roleSnap.data() == null) {
          throw Exception('Selected role no longer exists.');
        }
        resolvedRoleTitle = (roleSnap.data()!['title'] ?? resolvedRoleTitle)
            .toString()
            .trim();
      }

      final existing = await transaction.get(inviteRef);
      if (existing.exists) {
        final data = existing.data() ?? const <String, dynamic>{};
        final expires = data['expiresAt'];
        final expired =
            expires is Timestamp &&
            !DateTime.now().toUtc().isBefore(expires.toDate().toUtc());
        final sameOperation =
            data['createdBy'] == actorId &&
            data['projectId'] == projectId &&
            data['invitationType'] == invitationType &&
            (data['roleId'] ?? '') == (cleanRoleId ?? '') &&
            data['roleTitle'] == resolvedRoleTitle &&
            (data['maxUses'] as num?)?.toInt() == maxUses;
        if (!sameOperation) {
          throw Exception('Invitation request key was already used.');
        }
        if (data['status'] != 'pending' ||
            expired ||
            ((data['usedCount'] as num?)?.toInt() ?? 0) >=
                ((data['maxUses'] as num?)?.toInt() ?? 1)) {
          throw Exception(
            'This invitation expired or is no longer active. Start a new invitation.',
          );
        }
        return;
      }

      transaction.set(inviteRef, {
        'id': inviteId,
        'projectId': projectId,
        'invitationType': invitationType,
        if (cleanRoleId != null && cleanRoleId.isNotEmpty)
          'roleId': cleanRoleId,
        'roleTitle': resolvedRoleTitle,
        'createdBy': actorId,
        'status': 'pending',
        'maxUses': maxUses,
        'usedCount': 0,
        'createdAt': FieldValue.serverTimestamp(),
        'expiresAt': expiresAt,
      });
    });

    return AppLinks.inviteUri(
      projectId: projectId,
      inviteId: inviteId,
    ).toString();
  }

  @override
  Future<void> revokeProjectInvitation({
    required String projectId,
    required String inviteId,
    required String actorId,
  }) async {
    final project = _project(projectId);
    final inviteRef = project.collection('invitations').doc(inviteId);
    await _firestore.runTransaction((transaction) async {
      final projectSnap = await transaction.get(project);
      if (!projectSnap.exists || projectSnap.data() == null) {
        throw Exception('Project not found.');
      }
      final data = projectSnap.data()!;
      final isPrimary = (data['createdByUserId'] ?? '').toString() == actorId;
      if (!isPrimary) {
        final memberSnap = await transaction.get(
          project.collection('members').doc(actorId),
        );
        final mData = memberSnap.data();
        final perms = Map<String, dynamic>.from(
          mData?['permissions'] ?? const <String, dynamic>{},
        );
        if (!memberSnap.exists ||
            mData?['leadershipRole'] != 'coLeader' ||
            !_hasPermissionOrLegacy(
              perms,
              'inviteMembers',
              'manageApplications',
            )) {
          throw Exception('You do not have permission to revoke invitations.');
        }
      }
      final inviteSnap = await transaction.get(inviteRef);
      if (!inviteSnap.exists) throw Exception('Invitation not found.');
      transaction.update(inviteRef, {
        'status': 'revoked',
        'revokedAt': FieldValue.serverTimestamp(),
        'revokedBy': actorId,
      });
    });
  }

  @override
  Future<void> acceptProjectInvitation({
    required String projectId,
    required String inviteId,
    required String actorId,
  }) async {
    final authenticatedUid = _auth.currentUser?.uid;
    if (authenticatedUid == null || authenticatedUid != actorId) {
      throw StateError('Sign in again before accepting this invitation.');
    }
    await _invitationClient.accept(projectId: projectId, inviteId: inviteId);
  }

  Future<void> _assertCanEditTeamStructure(
    Transaction transaction,
    DocumentReference<Map<String, dynamic>> projectRef,
    Map<String, dynamic> projectData,
    String actorId,
  ) async {
    final isPrimary =
        (projectData['createdByUserId'] ?? '').toString() == actorId;
    if (isPrimary) return;
    final memberSnap = await transaction.get(
      projectRef.collection('members').doc(actorId),
    );
    final memberData = memberSnap.data();
    final leadership = (memberData?['leadershipRole'] ?? '').toString();
    final perms = Map<String, dynamic>.from(
      memberData?['permissions'] ?? const <String, dynamic>{},
    );
    if (!memberSnap.exists ||
        leadership != 'coLeader' ||
        !_hasPermissionOrLegacy(perms, 'manageRoles', 'editProject')) {
      throw Exception('You do not have permission to edit team structure.');
    }
  }

  @override
  Future<void> upsertRequiredRole({
    required String projectId,
    required String actorId,
    String? roleId,
    required String title,
    required String subtitle,
    required String category,
    required int totalSeats,
    String? trackId,
    List<String> skills = const [],
    List<Map<String, dynamic>>? skillRequirements,
  }) async {
    final cleanTitle = title.trim();
    if (cleanTitle.isEmpty) throw Exception('Role title is required.');
    if (totalSeats < 0) throw Exception('Total seats cannot be negative.');

    final projectRef = _project(projectId);
    // Firestore-generated IDs avoid collisions when two leaders add a role in
    // the same millisecond. Callers editing an existing role keep its ID.
    final resolvedRoleId = (roleId != null && roleId.trim().isNotEmpty)
        ? roleId.trim()
        : projectRef.collection('requiredRoles').doc().id;
    final roleSkills =
        skillRequirements ??
        skills.map((skill) => <String, dynamic>{'name': skill}).toList();
    await _roleClient.upsertRole(
      projectId: projectId,
      roleId: resolvedRoleId,
      title: cleanTitle,
      subtitle: subtitle.trim(),
      category: category.trim().isEmpty ? 'custom' : category.trim(),
      totalSeats: totalSeats,
      trackId: trackId,
      skills: roleSkills,
    );
  }

  @override
  Future<void> deleteRequiredRole({
    required String projectId,
    required String actorId,
    required String roleId,
  }) async {
    await _roleClient.deleteRole(projectId: projectId, roleId: roleId);
  }

  @override
  Future<void> addProjectTrack({
    required String projectId,
    required String actorId,
    required String trackId,
  }) async {
    final cleanTrackId = trackId.trim();
    if (cleanTrackId.isEmpty) throw Exception('Track ID is required.');
    final projectRef = _project(projectId);
    await _firestore.runTransaction((transaction) async {
      final projectSnap = await transaction.get(projectRef);
      if (!projectSnap.exists || projectSnap.data() == null) {
        throw Exception('Project not found.');
      }
      final projectData = projectSnap.data()!;
      await _assertCanEditTeamStructure(
        transaction,
        projectRef,
        projectData,
        actorId,
      );
      final currentTracks = List<String>.from(
        projectData['selectedTrackIds'] ?? const [],
      );
      if (!currentTracks.contains(cleanTrackId)) {
        currentTracks.add(cleanTrackId);
      }
      transaction.update(projectRef, {
        'selectedTrackIds': currentTracks,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  @override
  Future<void> removeProjectTrack({
    required String projectId,
    required String actorId,
    required String trackId,
  }) async {
    final projectRef = _project(projectId);
    final rolesInTrack = await projectRef
        .collection('requiredRoles')
        .where('trackId', isEqualTo: trackId)
        .get();
    await _firestore.runTransaction((transaction) async {
      final projectSnap = await transaction.get(projectRef);
      if (!projectSnap.exists || projectSnap.data() == null) {
        throw Exception('Project not found.');
      }
      final projectData = projectSnap.data()!;
      await _assertCanEditTeamStructure(
        transaction,
        projectRef,
        projectData,
        actorId,
      );
      // Re-read each role inside the transaction to prevent TOCTOU races.
      for (final doc in rolesInTrack.docs) {
        final roleSnap = await transaction.get(doc.reference);
        final filled = (roleSnap.data()?['filledSeats'] as num?)?.toInt() ?? 0;
        if (filled > 0) {
          throw Exception('Cannot remove track while it has occupied roles.');
        }
      }
      final currentTracks = List<String>.from(
        projectData['selectedTrackIds'] ?? const [],
      )..remove(trackId);
      transaction.update(projectRef, {
        'selectedTrackIds': currentTracks,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
