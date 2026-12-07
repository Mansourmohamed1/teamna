
import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../models/user_profile_model.dart';

class ProfileFirebaseDataSource {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  static const String _cloudName = 'iqlawknc';
  static const String _uploadPreset = 't2mna_profile_images';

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

  // Upload profile image to Cloudinary and return its URL.
  Future<String> uploadProfileImage(File image) async {
    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/$_cloudName/image/upload',
    );

    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = _uploadPreset
      ..files.add(
        await http.MultipartFile.fromPath('file', image.path),
      );

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode != 200) {
      throw Exception('Image upload failed: ${response.body}');
    }

    final responseData = jsonDecode(response.body);
    final imageUrl = responseData['secure_url'] as String?;

    if (imageUrl == null || imageUrl.isEmpty) {
      throw Exception('Cloudinary did not return an image URL');
    }

    return imageUrl;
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
    await _userDocument.set(
      data,
      SetOptions(merge: true),
    );
  }
}
