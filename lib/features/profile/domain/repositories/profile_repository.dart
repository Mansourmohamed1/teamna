import 'dart:io';

import 'package:t2mna/features/profile/data/models/user_profile_model.dart';

abstract class ProfileRepository {
  Stream<UserProfileModel> watchMyProfile();
  Stream<UserProfileModel> watchUserProfile(String userId);
  Future<void> updateProfile(UserProfileModel profile);
  Future<String> uploadProfileImage(File image);
}
