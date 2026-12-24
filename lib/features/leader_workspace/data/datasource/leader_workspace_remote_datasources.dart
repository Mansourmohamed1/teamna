import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:t2mna/core/di/injection.dart';
import 'package:t2mna/features/notifications/data/services/notification_outbox_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:t2mna/features/leader_workspace/data/models/applicant_model.dart';
import 'package:t2mna/features/profile/data/models/user_profile_model.dart';

abstract class LeaderWorkspaceRemoteDataSource {
  Stream<List<ProjectApplicationModel>> getApplications({
    required String projectId,
  });
  Stream<UserProfileModel> getUserProfile({required String userId});
  Future<void> decideApplication({
    required String applicationId,
    required bool accepted,
    String? actorId,
  });
}

class LeaderWorkspaceRemoteDataSourceImpl
    implements LeaderWorkspaceRemoteDataSource {
  final FirebaseFirestore firestore;

  LeaderWorkspaceRemoteDataSourceImpl({FirebaseFirestore? firestore})
    : firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Stream<List<ProjectApplicationModel>> getApplications({
    required String projectId,
  }) {
    return firestore
        .collection('applications')
        .where('projectId', isEqualTo: projectId)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            return ProjectApplicationModel.fromJson(
              doc.data(),
              documentId: doc.id,
            );
          }).toList();
        });
  }

  @override
  Stream<UserProfileModel> getUserProfile({required String userId}) {
    return firestore.collection('users').doc(userId).snapshots().map((
      document,
    ) {
      if (!document.exists) {
        throw Exception('User profile not found');
      }

      final data = document.data();

      if (data == null) {
        throw Exception('User profile data is empty');
      }

      return UserProfileModel.fromJson(data);
    });
  }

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
  Future<void> decideApplication({
    required String applicationId,
    required bool accepted,
    String? actorId,
  }) async {
    final resolvedActorId =
        (actorId ?? FirebaseAuth.instance.currentUser?.uid ?? '').trim();
    if (resolvedActorId.isEmpty) {
      throw Exception('Sign in to review applications.');
    }

    final applicationRef = firestore
        .collection('applications')
        .doc(applicationId);

    final preAppSnap = await applicationRef.get();
    final preProjectId = (preAppSnap.data()?['projectId'] ?? '').toString();
    final preRoleId = (preAppSnap.data()?['roleId'] ?? '').toString().trim();
    final preRoleTitle = (preAppSnap.data()?['roleTitle'] ?? '').toString();
    final preProjectRef = preProjectId.isNotEmpty
        ? firestore.collection('projects').doc(preProjectId)
        : null;
    final preRoleRef = !accepted || preProjectRef == null
        ? null
        : preRoleId.isNotEmpty
        ? preProjectRef.collection('requiredRoles').doc(preRoleId)
        : await _findMatchingRoleRef(preProjectRef, preRoleTitle);

    await firestore.runTransaction((transaction) async {
      final applicationSnapshot = await transaction.get(applicationRef);

      if (!applicationSnapshot.exists) {
        throw Exception('Application not found.');
      }

      final data = applicationSnapshot.data();
      if (data == null) {
        throw Exception('Application data is empty.');
      }

      final currentStatus = (data['status'] ?? 'pending')
          .toString()
          .toLowerCase();
      if (currentStatus != 'pending') {
        throw Exception('This application has already been reviewed.');
      }

      final projectId = (data['projectId'] ?? '').toString();
      final applicantId = (data['applicantId'] ?? '').toString();
      final roleId = (data['roleId'] ?? '').toString().trim();
      final roleTitle = (data['roleTitle'] ?? '').toString();
      if (projectId.isEmpty || applicantId.isEmpty) {
        throw Exception('Project ID or applicant ID is missing.');
      }

      final projectRef = firestore.collection('projects').doc(projectId);
      final projectSnapshot = await transaction.get(projectRef);
      if (!projectSnapshot.exists || projectSnapshot.data() == null) {
        throw Exception('Project not found.');
      }
      final projectData = projectSnapshot.data()!;

      final isPrimaryLeader =
          (projectData['createdByUserId'] ?? '').toString() == resolvedActorId;
      if (!isPrimaryLeader) {
        final actorMemberSnap = await transaction.get(
          projectRef.collection('members').doc(resolvedActorId),
        );
        final actorData = actorMemberSnap.data();
        final leadershipRole = (actorData?['leadershipRole'] ?? '').toString();
        final permissions = Map<String, dynamic>.from(
          actorData?['permissions'] ?? const <String, dynamic>{},
        );
        final canReview =
            actorMemberSnap.exists &&
            leadershipRole == 'coLeader' &&
            permissions['manageApplications'] == true;
        if (!canReview) {
          throw Exception('You do not have permission to review applications.');
        }
      }

      final memberRef = projectRef.collection('members').doc(applicantId);
      final memberSnapshot = await transaction.get(memberRef);
      final roleSnapshot =
          accepted && preRoleRef != null && projectId == preProjectId
          ? await transaction.get(preRoleRef)
          : null;

      if (accepted) {
        if (roleId.isNotEmpty &&
            (projectId != preProjectId ||
                preRoleRef == null ||
                preRoleRef.id != roleId ||
                roleSnapshot == null ||
                !roleSnapshot.exists)) {
          throw Exception(
            'The selected role is no longer available. Review the application before accepting it.',
          );
        }
        if (memberSnapshot.exists) {
          throw Exception('This applicant is already a project member.');
        }

        if (roleSnapshot != null && roleSnapshot.exists) {
          final roleData = roleSnapshot.data()!;
          final totalSeats = (roleData['totalSeats'] as num?)?.toInt() ?? 0;
          final filledSeats = (roleData['filledSeats'] as num?)?.toInt() ?? 0;
          if (totalSeats > 0 && filledSeats >= totalSeats) {
            throw Exception('No open seats remain for the $roleTitle role.');
          }
          final nextFilled = filledSeats + 1;
          transaction.update(roleSnapshot.reference, {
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
          'userId': applicantId,
          'role': roleTitle,
          if (roleId.isNotEmpty) 'roleId': roleId,
          'leadershipRole': 'member',
          'permissions': <String, bool>{},
          'joinedAt': FieldValue.serverTimestamp(),
        });

        transaction.update(projectRef, {
          'activeMembers': currentActive + 1,
          if (hasOpenSeats)
            'totalOpenSeats': currentOpenSeats > 0 ? currentOpenSeats - 1 : 0,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      transaction.update(applicationRef, {
        'status': accepted ? 'accepted' : 'rejected',
        'reviewedAt': FieldValue.serverTimestamp(),
      });
    });

    if (getIt.isRegistered<NotificationOutboxService>()) {
      final status = accepted ? 'accepted' : 'rejected';
      unawaited(
        getIt<NotificationOutboxService>().enqueueAndFlush(
          eventId: 'app_${status}_$applicationId',
          endpoint: '/events/application-updated',
          payload: {
            'applicationId': applicationId,
            'eventType': 'application_$status',
          },
        ),
      );
    }
  }
}
