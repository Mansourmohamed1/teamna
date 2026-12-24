import 'dart:developer' as developer;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_meeting_model.dart';

abstract class MeetingRoomRemoteDataSource {
  Stream<List<WorkspaceMeetingModel>> watchMeetings(String projectId);

  Future<List<MeetingParticipantOption>> getProjectParticipants({
    required String projectId,
    required String actorId,
  });

  Future<void> updateMeetingStatus({
    required String projectId,
    required String meetingId,
    required String actorId,
    required MeetingStatus nextStatus,
  });

  Future<void> updateMeetingParticipants({
    required String projectId,
    required String meetingId,
    required String actorId,
    required List<String> participantIds,
  });
}

class MeetingRoomRemoteDataSourceImpl implements MeetingRoomRemoteDataSource {
  MeetingRoomRemoteDataSourceImpl({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> _project(String projectId) =>
      _firestore.collection('projects').doc(projectId);

  @override
  Stream<List<WorkspaceMeetingModel>> watchMeetings(String projectId) {
    return _project(projectId)
        .collection('meetings')
        .orderBy('scheduledAt', descending: false)
        .snapshots()
        .map((snap) {
          final meetings = <WorkspaceMeetingModel>[];
          for (final document in snap.docs) {
            try {
              meetings.add(
                WorkspaceMeetingModel.fromMap(document.id, document.data()),
              );
            } on FormatException catch (error, stackTrace) {
              developer.log(
                'Skipping malformed meeting document ${document.id}: $error',
                name: 'MeetingRoomRemoteDataSource',
                stackTrace: stackTrace,
              );
            } on TypeError catch (error, stackTrace) {
              developer.log(
                'Skipping meeting document ${document.id} with invalid field types: $error',
                name: 'MeetingRoomRemoteDataSource',
                stackTrace: stackTrace,
              );
            }
          }
          return meetings;
        });
  }

  @override
  Future<List<MeetingParticipantOption>> getProjectParticipants({
    required String projectId,
    required String actorId,
  }) async {
    final members = await _project(projectId).collection('members').get();
    final options = await Future.wait(
      members.docs.where((member) => member.id != actorId).map((member) async {
        var name = (member.data()['name'] ?? '').toString().trim();
        var email = '';
        try {
          final profile = await _firestore
              .collection('users')
              .doc(member.id)
              .get();
          final data = profile.data() ?? const <String, dynamic>{};
          if (name.isEmpty) {
            name = (data['fullName'] ?? data['name'] ?? '').toString().trim();
          }
          email = (data['email'] ?? '').toString().trim();
        } catch (_) {
          // Keep the project member selectable even if their profile is private
          // or temporarily unavailable; the Calendar data source will omit
          // invitations when no valid email can be resolved.
        }
        return MeetingParticipantOption(
          userId: member.id,
          displayName: name.isEmpty ? 'Project member' : name,
          email: email,
        );
      }),
    );
    options.sort(
      (a, b) => a.displayName.toLowerCase().compareTo(
        b.displayName.toLowerCase(),
      ),
    );
    return options;
  }

  @override
  Future<void> updateMeetingStatus({
    required String projectId,
    required String meetingId,
    required String actorId,
    required MeetingStatus nextStatus,
  }) async {
    final projectRef = _project(projectId);
    final meetingRef = projectRef.collection('meetings').doc(meetingId);

    await _firestore.runTransaction((transaction) async {
      final projectSnap = await transaction.get(projectRef);
      final meetingSnap = await transaction.get(meetingRef);
      if (!meetingSnap.exists || meetingSnap.data() == null) {
        throw Exception('Meeting not found.');
      }
      final data = meetingSnap.data()!;
      final organizerId = (data['organizerId'] ?? '').toString();
      final isOwner =
          (projectSnap.data()?['createdByUserId'] ?? '').toString() == actorId;
      var canManageByPermission = false;
      if (!isOwner && organizerId != actorId) {
        final actorMemberSnap = await transaction.get(
          projectRef.collection('members').doc(actorId),
        );
        final actorMember = actorMemberSnap.data();
        final permissions = Map<String, dynamic>.from(
          actorMember?['permissions'] as Map? ?? const <String, dynamic>{},
        );
        canManageByPermission =
            actorMember?['leadershipRole'] == 'coLeader' &&
            permissions['manageMeetings'] == true;
      }
      if (!isOwner && organizerId != actorId && !canManageByPermission) {
        throw Exception(
          'Only the meeting organizer, project leader, or an authorized co-leader can update status.',
        );
      }
      final current = WorkspaceMeetingModel.fromMap(meetingId, data).status;
      if (!WorkspaceMeetingModel.isValidTransition(current, nextStatus)) {
        throw Exception(
          'Invalid meeting transition from ${current.name} to ${nextStatus.name}.',
        );
      }
      transaction.update(meetingRef, {
        'status': nextStatus.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  @override
  Future<void> updateMeetingParticipants({
    required String projectId,
    required String meetingId,
    required String actorId,
    required List<String> participantIds,
  }) async {
    final projectRef = _project(projectId);
    final meetingRef = projectRef.collection('meetings').doc(meetingId);

    await _firestore.runTransaction((transaction) async {
      final projectSnap = await transaction.get(projectRef);
      final meetingSnap = await transaction.get(meetingRef);
      if (!meetingSnap.exists || meetingSnap.data() == null) {
        throw Exception('Meeting not found.');
      }
      final data = meetingSnap.data()!;
      final organizerId = (data['organizerId'] ?? '').toString();
      final ownerId = (projectSnap.data()?['createdByUserId'] ?? '').toString();
      final isOwner = ownerId == actorId;
      if (!isOwner && organizerId != actorId) {
        throw Exception('Only the organizer or leader can edit participants.');
      }
      final unique = <String>{organizerId, ...participantIds}.toList();
      for (final pid in unique) {
        if (pid == ownerId || pid == organizerId) continue;
        final pSnap = await transaction.get(
          projectRef.collection('members').doc(pid),
        );
        if (!pSnap.exists) {
          throw Exception('All participants must be project members.');
        }
      }
      transaction.update(meetingRef, {
        'participantIds': unique,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
