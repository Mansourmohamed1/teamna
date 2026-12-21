import 'dart:async';

import 'dart:convert';
import 'dart:math';
import 'package:t2mna/core/constants/app_links.dart';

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
  Future<String> createProjectInvitation({
    required String projectId,
    required String actorId,
    String roleTitle = 'Member',
    String? roleId,
    String invitationType = 'general',
    int maxUses = 1,
    int expiresInDays = 7,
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
      final currentStatus = (projectData['status'] ?? 'published').toString();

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
        if (currentStatus == 'completed' && requestedStatus == 'draft') {
          throw Exception('A completed project cannot be reverted to draft.');
        }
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

  @override
  Future<String> createProjectInvitation({
    required String projectId,
    required String actorId,
    String roleTitle = 'Member',
    String? roleId,
    String invitationType = 'general',
    int maxUses = 1,
    int expiresInDays = 7,
  }) async {
    if (maxUses < 1) throw Exception('maxUses must be at least 1.');
    if (expiresInDays < 1) {
      throw Exception('Expiration must be at least 1 day.');
    }
    final project = _project(projectId);
    final projectSnap = await project.get();
    if (!projectSnap.exists || projectSnap.data() == null) {
      throw Exception('Project not found.');
    }
    final projectData = projectSnap.data()!;
    final isPrimaryLeader =
        (projectData['createdByUserId'] ?? '').toString() == actorId;
    if (!isPrimaryLeader) {
      final memberSnap = await project.collection('members').doc(actorId).get();
      final memberData = memberSnap.data();
      final permissions = Map<String, dynamic>.from(
        memberData?['permissions'] ?? const <String, dynamic>{},
      );
      final canInvite =
          memberSnap.exists &&
          (memberData?['leadershipRole'] ?? '').toString() == 'coLeader' &&
          permissions['manageApplications'] == true;
      if (!canInvite) {
        throw Exception('You do not have permission to invite members.');
      }
    }

    final status = (projectData['status'] ?? '').toString().toLowerCase();
    final allowFriendInvites = projectData['allowFriendInvites'] != false;
    if (status == 'completed' || status == 'archived' || !allowFriendInvites) {
      throw Exception('Friend invitations are disabled for this project.');
    }

    String resolvedRoleTitle = roleTitle.trim().isEmpty
        ? 'Member'
        : roleTitle.trim();
    final cleanRoleId = roleId?.trim();
    if (invitationType == 'roleSpecific') {
      if (cleanRoleId == null || cleanRoleId.isEmpty) {
        throw Exception('Role-specific invitations require a valid roleId.');
      }
      final roleSnap =
          await project.collection('requiredRoles').doc(cleanRoleId).get();
      if (!roleSnap.exists || roleSnap.data() == null) {
        throw Exception('Selected role no longer exists.');
      }
      resolvedRoleTitle =
          (roleSnap.data()!['title'] ?? resolvedRoleTitle).toString().trim();
    }

    final random = Random.secure();
    final bytes = List<int>.generate(24, (_) => random.nextInt(256));
    final inviteId = base64UrlEncode(bytes).replaceAll('=', '');

    final inviteRef = project.collection('invitations').doc(inviteId);
    final expiresAt = Timestamp.fromDate(
      DateTime.now().toUtc().add(Duration(days: expiresInDays)),
    );
    await inviteRef.set({
      'id': inviteId,
      'projectId': projectId,
      'invitationType': invitationType,
      if (cleanRoleId != null && cleanRoleId.isNotEmpty) 'roleId': cleanRoleId,
      'roleTitle': resolvedRoleTitle,
      'createdBy': actorId,
      'status': 'pending',
      'maxUses': maxUses,
      'usedCount': 0,
      'createdAt': FieldValue.serverTimestamp(),
      'expiresAt': expiresAt,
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
            perms['manageApplications'] != true) {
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
    final project = _project(projectId);
    final inviteRef = project.collection('invitations').doc(inviteId);
    final memberRef = project.collection('members').doc(actorId);

    final preInviteSnap = await inviteRef.get();
    final preRoleTitle = (preInviteSnap.data()?['roleTitle'] ?? 'Member')
        .toString();
    final roleRef = await _findMatchingRoleRef(project, preRoleTitle);

    await _firestore.runTransaction((transaction) async {
      final projectSnap = await transaction.get(project);
      if (!projectSnap.exists || projectSnap.data() == null) {
        throw Exception('Project not found.');
      }
      final projectData = projectSnap.data()!;
      final status = (projectData['status'] ?? '').toString().toLowerCase();
      final allowFriendInvites = projectData['allowFriendInvites'] != false;
      if (status == 'completed' || status == 'archived' || !allowFriendInvites) {
        throw Exception('This project is no longer accepting invitations.');
      }

      final inviteSnap = await transaction.get(inviteRef);
      if (!inviteSnap.exists || inviteSnap.data() == null) {
        throw Exception('Invitation not found.');
      }
      final inviteData = inviteSnap.data()!;
      final inviteStatus = (inviteData['status'] ?? '').toString();
      if (inviteStatus != 'pending') {
        throw Exception('This invitation is no longer valid.');
      }
      final maxUses = (inviteData['maxUses'] as num?)?.toInt() ?? 1;
      final usedCount = (inviteData['usedCount'] as num?)?.toInt() ?? 0;
      if (usedCount >= maxUses) {
        throw Exception('This invitation has reached its usage limit.');
      }
      final expiresAt = inviteData['expiresAt'];
      if (expiresAt is Timestamp &&
          DateTime.now().toUtc().isAfter(expiresAt.toDate().toUtc())) {
        throw Exception('This invitation has expired.');
      }

      final memberSnap = await transaction.get(memberRef);
      if (memberSnap.exists) {
        throw Exception('You are already a member of this project.');
      }

      final inviteType = (inviteData['invitationType'] ?? '').toString();
      final inviteRoleId = (inviteData['roleId'] ?? '').toString().trim();
      final resolvedRoleRef = inviteRoleId.isNotEmpty
          ? project.collection('requiredRoles').doc(inviteRoleId)
          : roleRef;
      final roleSnap =
          resolvedRoleRef != null ? await transaction.get(resolvedRoleRef) : null;
      if (inviteType == 'roleSpecific' &&
          (roleSnap == null || !roleSnap.exists)) {
        throw Exception('The invited role no longer exists.');
      }
      if (roleSnap != null && roleSnap.exists) {
        final roleData = roleSnap.data()!;
        final totalSeats = (roleData['totalSeats'] as num?)?.toInt() ?? 0;
        final filledSeats = (roleData['filledSeats'] as num?)?.toInt() ?? 0;
        final roleTitle = (roleData['title'] ?? '').toString().trim().toLowerCase();
        final allMembersSnap = await project.collection('members').get();
        final actualAssigned = allMembersSnap.docs.where((m) {
          final d = m.data();
          final mRoleId = (d['roleId'] ?? '').toString().trim();
          final mRoleTitle = (d['role'] ?? '').toString().trim().toLowerCase();
          return (inviteRoleId.isNotEmpty && mRoleId == inviteRoleId) ||
              (roleTitle.isNotEmpty && mRoleTitle == roleTitle);
        }).length;
        final effectiveFilled =
            filledSeats > actualAssigned ? filledSeats : actualAssigned;
        if (totalSeats > 0 && effectiveFilled >= totalSeats) {
          throw Exception('No open seats remain for this role.');
        }
        final nextFilled = effectiveFilled + 1;
        transaction.update(roleSnap.reference, {
          'filledSeats': nextFilled,
          'filled': totalSeats > 0 ? nextFilled >= totalSeats : false,
        });
      } else if (projectData['totalOpenSeats'] is num &&
          (projectData['totalOpenSeats'] as num).toInt() <= 0) {
        throw Exception('This project has no remaining open seats.');
      }

      final currentActive =
          (projectData['activeMembers'] as num?)?.toInt() ?? 1;
      final hasOpenSeats = projectData['totalOpenSeats'] is num;
      final currentOpenSeats = hasOpenSeats
          ? (projectData['totalOpenSeats'] as num).toInt()
          : 0;

      transaction.set(memberRef, {
        'userId': actorId,
        'role': preRoleTitle,
        if (inviteRoleId.isNotEmpty) 'roleId': inviteRoleId,
        'leadershipRole': 'member',
        'permissions': <String, bool>{},
        'joinedAt': FieldValue.serverTimestamp(),
      });

      transaction.update(project, {
        'activeMembers': currentActive + 1,
        if (hasOpenSeats)
          'totalOpenSeats': currentOpenSeats > 0 ? currentOpenSeats - 1 : 0,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      final nextUsed = usedCount + 1;
      final nextStatus = nextUsed >= maxUses
          ? (maxUses == 1 ? 'accepted' : 'exhausted')
          : 'pending';
      transaction.update(inviteRef, {
        'status': nextStatus,
        'usedCount': nextUsed,
        'acceptedBy': actorId,
        'acceptedAt': FieldValue.serverTimestamp(),
      });
    });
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
        perms['editProject'] != true) {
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
  }) async {
    final cleanTitle = title.trim();
    if (cleanTitle.isEmpty) throw Exception('Role title is required.');
    if (totalSeats < 0) throw Exception('Total seats cannot be negative.');

    final projectRef = _project(projectId);
    final resolvedRoleId = (roleId != null && roleId.trim().isNotEmpty)
        ? roleId.trim()
        : 'role_${DateTime.now().millisecondsSinceEpoch}';
    final roleRef = projectRef.collection('requiredRoles').doc(resolvedRoleId);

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

      final roleSnap = await transaction.get(roleRef);
      final existingData = roleSnap.data();
      final filledSeats = (existingData?['filledSeats'] as num?)?.toInt() ?? 0;
      final existingTitle = (existingData?['title'] ?? '')
          .toString()
          .trim()
          .toLowerCase();
      final membersSnap = await projectRef.collection('members').get();
      final actualAssigned = membersSnap.docs.where((m) {
        final data = m.data();
        final mRoleId = (data['roleId'] ?? '').toString().trim();
        final mRoleTitle = (data['role'] ?? '').toString().trim().toLowerCase();
        return (mRoleId.isNotEmpty && mRoleId == resolvedRoleId) ||
            (existingTitle.isNotEmpty && mRoleTitle == existingTitle);
      }).length;
      final effectiveOccupied =
          filledSeats > actualAssigned ? filledSeats : actualAssigned;
      final oldTotalSeats = (existingData?['totalSeats'] as num?)?.toInt() ?? 0;
      final oldOpenSeats =
          oldTotalSeats > effectiveOccupied
              ? oldTotalSeats - effectiveOccupied
              : 0;

      if (totalSeats < effectiveOccupied) {
        throw Exception(
          'Cannot reduce seats below $effectiveOccupied assigned member(s).',
        );
      }

      final newOpenSeats = totalSeats - effectiveOccupied;
      final currentProjectOpen =
          (projectData['totalOpenSeats'] as num?)?.toInt() ?? 0;
      final nextProjectOpen =
          currentProjectOpen + (newOpenSeats - oldOpenSeats);

      transaction.set(roleRef, {
        'id': resolvedRoleId,
        'title': cleanTitle,
        'subtitle': subtitle.trim(),
        'category': category.trim().isEmpty ? 'custom' : category.trim(),
        'totalSeats': totalSeats,
        'filledSeats': filledSeats,
        'filled': totalSeats > 0 ? filledSeats >= totalSeats : false,
        if (trackId != null && trackId.trim().isNotEmpty)
          'trackId': trackId.trim(),
        if (skills.isNotEmpty) 'skills': skills,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      transaction.update(projectRef, {
        'totalOpenSeats': nextProjectOpen < 0 ? 0 : nextProjectOpen,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  @override
  Future<void> deleteRequiredRole({
    required String projectId,
    required String actorId,
    required String roleId,
  }) async {
    final projectRef = _project(projectId);
    final roleRef = projectRef.collection('requiredRoles').doc(roleId);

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

      final roleSnap = await transaction.get(roleRef);
      if (!roleSnap.exists || roleSnap.data() == null) {
        throw Exception('Role not found.');
      }
      final roleData = roleSnap.data()!;
      final filledSeats = (roleData['filledSeats'] as num?)?.toInt() ?? 0;
      final roleTitle = (roleData['title'] ?? '')
          .toString()
          .trim()
          .toLowerCase();
      final membersSnap = await projectRef.collection('members').get();
      final actualAssigned = membersSnap.docs.where((m) {
        final data = m.data();
        final mRoleId = (data['roleId'] ?? '').toString().trim();
        final mRoleTitle = (data['role'] ?? '').toString().trim().toLowerCase();
        return (mRoleId.isNotEmpty && mRoleId == roleId) ||
            (roleTitle.isNotEmpty && mRoleTitle == roleTitle);
      }).length;
      final effectiveOccupied =
          filledSeats > actualAssigned ? filledSeats : actualAssigned;
      if (effectiveOccupied > 0) {
        throw Exception(
          'Cannot delete an occupied role ($effectiveOccupied assigned member(s)).',
        );
      }

      final totalSeats = (roleData['totalSeats'] as num?)?.toInt() ?? 0;
      final currentProjectOpen =
          (projectData['totalOpenSeats'] as num?)?.toInt() ?? 0;
      final nextProjectOpen = currentProjectOpen - totalSeats;

      transaction.delete(roleRef);
      transaction.update(projectRef, {
        'totalOpenSeats': nextProjectOpen < 0 ? 0 : nextProjectOpen,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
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
          throw Exception(
            'Cannot remove track while it has occupied roles.',
          );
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
