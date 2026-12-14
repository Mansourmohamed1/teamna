import 'dart:io';

import 'package:t2mna/features/profile/data/models/user_profile_model.dart';
import 'package:t2mna/features/profile/domain/entities/profile_project_entity.dart';
import 'package:t2mna/features/profile/domain/repositories/profile_repository.dart';

class ProfileUseCases {
  ProfileUseCases(this._repository);

  final ProfileRepository _repository;

  Stream<UserProfileModel> watchMyProfile() => _repository.watchMyProfile();

  Stream<UserProfileModel> watchUserProfile(String userId) =>
      _repository.watchUserProfile(userId);

  Future<void> updateProfile(UserProfileModel profile) =>
      _repository.updateProfile(profile);

  Future<String> uploadProfileImage(File image) =>
      _repository.uploadProfileImage(image);

  Future<ProfileProjectsData> getUserProjects({String? userId}) =>
      _repository.getUserProjects(userId: userId);
}
