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

    final data = <String, dynamic>{
      'name': profile.fullName,
      'fullName': profile.fullName,
      'role': roleParts.first.trim(),
      'roleAndCity': profile.roleAndCity,
      'bio': profile.bio,
      'githubUrl': profile.githubUrl,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (roleParts.length > 1) {
      data['city'] = roleParts.sublist(1).join('·').trim();
    }

    // Update the image only when a valid URL exists.
    // This prevents deleting the previously saved image.
    final photoUrl = profile.photoUrl?.trim();

    if (photoUrl != null && photoUrl.isNotEmpty) {
      data['photoUrl'] = photoUrl;
      data['profileImage'] = photoUrl;
    }

    // Merge keeps all existing Profile Wizard fields.
    await _userDocument.set(data, SetOptions(merge: true));
  }
}
