import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:t2mna/core/services/upload/cloudinary_upload_service.dart';
import 'package:t2mna/core/services/upload/media_upload_service.dart';
import 'package:t2mna/features/profile/domain/entities/profile_project_entity.dart';

import '../models/user_profile_model.dart';

class ProfileFirebaseDataSource {
  ProfileFirebaseDataSource({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    MediaUploadService? uploadService,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance,
       _uploadService = uploadService ?? CloudinaryUploadService();

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final MediaUploadService _uploadService;

  DocumentReference<Map<String, dynamic>> get _userDocument {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('No user is currently logged in');
    }

    return _firestore.collection('users').doc(user.uid);
  }

  Future<Map<String, dynamic>?> getProfileData() async {
    final snapshot = await _userDocument.get();

    if (!snapshot.exists) {
      return null;
    }

    return snapshot.data();
  }

  Stream<UserProfileModel> watchProfile({String? userId}) {
    final targetUid = (userId != null && userId.trim().isNotEmpty)
        ? userId.trim()
        : _auth.currentUser?.uid;
    if (targetUid == null || targetUid.isEmpty) {
      return Stream.error(Exception('No user is currently logged in'));
    }
    return _firestore.collection('users').doc(targetUid).snapshots().map((doc) {
      if (!doc.exists || doc.data() == null) {
        return UserProfileModel(
          uid: targetUid,
          initials: 'U',
          fullName: 'Developer',
          roleAndCity: '',
          batchTag: '',
          trackTag: '',
          bio: '',
          isVerified: false,
          verificationTitle: 'Not Verified',
          verificationDate: '',
          projectsCount: 0,
          applicationsCount: 0,
          avgMatchPercentage: 0,
          skills: const [],
          primarySkill: '',
          recentActivities: const [],
        );
      }
      return UserProfileModel.fromJson({...doc.data()!, 'uid': doc.id});
    });
  }

  // Upload profile image via shared MediaUploadService (Cloudinary) and return its URL.
  Future<String> uploadProfileImage(File image) {
    return _uploadService.uploadFile(
      file: image,
      fileType: UploadFileType.image,
      folder: 'profile_images',
    );
  }

  Future<void> saveProfile(UserProfileModel profile) async {
    final roleParts = profile.roleAndCity.split('·');
    final resolvedRole = profile.role.trim().isNotEmpty
        ? profile.role.trim()
        : roleParts.first.trim();
    final resolvedCity = profile.city.trim().isNotEmpty
        ? profile.city.trim()
        : (roleParts.length > 1 ? roleParts.sublist(1).join('·').trim() : '');
    final resolvedRoleAndCity = [
      resolvedRole,
      resolvedCity,
    ].where((e) => e.isNotEmpty).join(' · ');

    final data = <String, dynamic>{
      'name': profile.fullName.trim(),
      'fullName': profile.fullName.trim(),
      'role': resolvedRole,
      'city': resolvedCity,
      'roleAndCity': resolvedRoleAndCity,
      'bio': profile.bio.trim(),
      'skills': profile.skills,
      'githubUrl': profile.githubUrl.trim(),
      'linkedinUrl': profile.linkedinUrl.trim(),
      'portfolioUrl': profile.portfolioUrl.trim(),
      'behanceUrl': profile.behanceUrl.trim(),
      'dribbbleUrl': profile.dribbbleUrl.trim(),
      'customLinks': profile.customLinks.map((e) => e.toJson()).toList(),
      'availability': profile.availability.trim(),
      'weeklyHours': profile.weeklyHours,
      'workMode': profile.workMode.trim(),
      'lookingForProjects': profile.lookingForProjects,
      'visibility': {
        'showLinks': profile.showLinksPublicly,
        'showStats': profile.showStatsPublicly,
        'showTraining': profile.showTrainingPublicly,
      },
      'updatedAt': FieldValue.serverTimestamp(),
    };

    // Update the image only when a valid URL exists.
    // This prevents deleting the previously saved image.
    final photoUrl = profile.photoUrl?.trim();

    if (photoUrl != null && photoUrl.isNotEmpty) {
      data['photoUrl'] = photoUrl;
      data['profileImage'] = photoUrl;
    }

    // Merge keeps all existing Profile Wizard & verification fields.
    await _userDocument.set(data, SetOptions(merge: true));
  }

  Future<ProfileProjectsData> getUserProjects({String? userId}) async {
    final targetUid = (userId != null && userId.trim().isNotEmpty)
        ? userId.trim()
        : _auth.currentUser?.uid;
    if (targetUid == null || targetUid.isEmpty) {
      throw Exception('No user is currently logged in');
    }

    final projectsById = <String, ProfileProjectEntity>{};
    final membershipByProjectId = <String, Map<String, dynamic>>{};

    // 1. Query projects created by the user.
    final createdSnap = await _firestore
        .collection('projects')
        .where('createdByUserId', isEqualTo: targetUid)
        .get();

    for (final doc in createdSnap.docs) {
      projectsById[doc.id] = _mapProjectDoc(
        doc.id,
        doc.data(),
        targetUid: targetUid,
      );
    }

    // 2. Query projects where the user has a membership document.
    try {
      final memberSnap = await _firestore
          .collectionGroup('members')
          .where('uid', isEqualTo: targetUid)
          .get();

      for (final memberDoc in memberSnap.docs) {
        final projectRef = memberDoc.reference.parent.parent;
        if (projectRef == null) continue;
        membershipByProjectId[projectRef.id] = memberDoc.data();
      }
    } catch (e) {
      debugPrint('Profile members collectionGroup query failed: $e');
    }

    // 3. Batch-fetch any member projects not already fetched in step 1.
    final missingIds = membershipByProjectId.keys
        .where((id) => !projectsById.containsKey(id))
        .toList();

    const chunkSize = 10;
    for (var i = 0; i < missingIds.length; i += chunkSize) {
      final end = (i + chunkSize < missingIds.length)
          ? i + chunkSize
          : missingIds.length;
      final chunk = missingIds.sublist(i, end);

      try {
        final snap = await _firestore
            .collection('projects')
            .where(FieldPath.documentId, whereIn: chunk)
            .get();
        for (final doc in snap.docs) {
          projectsById[doc.id] = _mapProjectDoc(
            doc.id,
            doc.data(),
            targetUid: targetUid,
            memberData: membershipByProjectId[doc.id],
          );
        }
      } catch (e) {
        debugPrint('Batch profile project fetch fallback: $e');
        await Future.wait(
          chunk.map((id) async {
            try {
              final doc = await _firestore.collection('projects').doc(id).get();
              if (doc.exists && doc.data() != null) {
                projectsById[doc.id] = _mapProjectDoc(
                  doc.id,
                  doc.data()!,
                  targetUid: targetUid,
                  memberData: membershipByProjectId[doc.id],
                );
              }
            } catch (_) {}
          }),
        );
      }
    }

    // Enrich created projects with membership data if present.
    for (final entry in membershipByProjectId.entries) {
      final existing = projectsById[entry.key];
      if (existing != null) {
        final mData = entry.value;
        final memberStatus = (mData['status'] ?? 'active')
            .toString()
            .trim()
            .toLowerCase();
        final isActive =
            memberStatus != 'inactive' &&
            memberStatus != 'left' &&
            memberStatus != 'removed';
        final role =
            (mData['leadershipRole'] ?? mData['role'] ?? existing.userRole)
                .toString()
                .trim();
        projectsById[entry.key] = ProfileProjectEntity(
          id: existing.id,
          title: existing.title,
          description: existing.description,
          domain: existing.domain,
          status: existing.status,
          coverImageUrl: existing.coverImageUrl,
          activeMembers: existing.activeMembers,
          totalOpenSeats: existing.totalOpenSeats,
          attachmentCount: existing.attachmentCount,
          isOwner: existing.isOwner,
          isActiveMember: isActive,
          userRole: role.isEmpty ? existing.userRole : role,
          createdAt: existing.createdAt,
        );
      }
    }

    final projects = projectsById.values.toList()
      ..sort((a, b) {
        final aDate = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bDate = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bDate.compareTo(aDate);
      });

    final totalProjects = projects.length;
    final completedProjects = projects.where((p) => p.isCompleted).length;
    final activeProjects = projects
        .where((p) => p.isActiveMember && !p.isCompleted && !p.isArchived)
        .length;

    return ProfileProjectsData(
      projects: projects,
      stats: ProfileProjectStats(
        totalProjects: totalProjects,
        activeProjects: activeProjects,
        completedProjects: completedProjects,
      ),
    );
  }

  ProfileProjectEntity _mapProjectDoc(
    String id,
    Map<String, dynamic> data, {
    required String targetUid,
    Map<String, dynamic>? memberData,
  }) {
    final ownerId = (data['createdByUserId'] ?? '').toString().trim();
    final isOwner = ownerId == targetUid;
    final memberStatus = (memberData?['status'] ?? 'active')
        .toString()
        .trim()
        .toLowerCase();
    final isActiveMember =
        memberStatus != 'inactive' &&
        memberStatus != 'left' &&
        memberStatus != 'removed';
    final leadershipRole = (memberData?['leadershipRole'] ?? '')
        .toString()
        .trim();
    final specificRole = (memberData?['role'] ?? '').toString().trim();
    final String role;
    if (isOwner || leadershipRole == 'leader') {
      role = 'Leader';
    } else if (leadershipRole == 'coLeader') {
      role = 'Co-Leader';
    } else if (specificRole.isNotEmpty) {
      role = specificRole;
    } else {
      role = 'Member';
    }

    DateTime? createdAt;
    final rawCreatedAt = data['createdAt'];
    if (rawCreatedAt is Timestamp) {
      createdAt = rawCreatedAt.toDate();
    } else if (rawCreatedAt is DateTime) {
      createdAt = rawCreatedAt;
    }

    return ProfileProjectEntity(
      id: id,
      title: (data['projectName'] ?? 'Untitled Project').toString().trim(),
      description: (data['problemStatement'] ?? '').toString().trim(),
      domain: (data['domainId'] ?? '').toString().trim(),
      status: (data['status'] ?? 'published').toString().trim(),
      coverImageUrl: (data['coverImage'] ?? data['imageUrl'])?.toString(),
      activeMembers: (data['activeMembers'] as num?)?.toInt() ?? 1,
      totalOpenSeats: (data['totalOpenSeats'] as num?)?.toInt() ?? 0,
      attachmentCount: (data['attachmentCount'] as num?)?.toInt() ?? 0,
      isOwner: isOwner,
      isActiveMember: isActiveMember,
      userRole: role.isEmpty ? (isOwner ? 'leader' : 'member') : role,
      createdAt: createdAt,
    );
  }
}
