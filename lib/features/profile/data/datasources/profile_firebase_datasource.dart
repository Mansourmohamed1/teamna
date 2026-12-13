import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:t2mna/core/services/upload/cloudinary_upload_service.dart';
import 'package:t2mna/core/services/upload/media_upload_service.dart';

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
      return UserProfileModel.fromJson({
        ...doc.data()!,
        'uid': doc.id,
      });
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
    final resolvedRoleAndCity = [resolvedRole, resolvedCity]
        .where((e) => e.isNotEmpty)
        .join(' · ');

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
}
