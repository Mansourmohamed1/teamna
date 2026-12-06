
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/user_profile_model.dart';

class ProfileFirebaseDataSource {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

 
  static const String _userId = 'demo_user';

  DocumentReference<Map<String, dynamic>> get _userDocument =>
      _firestore.collection('users').doc(_userId);

  
  Future<Map<String, dynamic>?> getProfileData() async {
    final snapshot = await _userDocument.get();

    if (!snapshot.exists) {
      return null;
    }

    return snapshot.data();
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

    
    await _userDocument.set(data, SetOptions(merge: true));
  }
}
