import 'dart:io';

import 'package:t2mna/features/profile/data/datasources/profile_firebase_datasource.dart';
import 'package:t2mna/features/profile/data/models/user_profile_model.dart';
import 'package:t2mna/features/profile/domain/entities/profile_project_entity.dart';
import 'package:t2mna/features/profile/domain/repositories/profile_repository.dart';

class ProfileRepositoryImpl implements ProfileRepository {
  ProfileRepositoryImpl(this._dataSource);

  final ProfileFirebaseDataSource _dataSource;

  @override
  Stream<UserProfileModel> watchMyProfile() => _dataSource.watchProfile();

  @override
  Stream<UserProfileModel> watchUserProfile(String userId) =>
      _dataSource.watchProfile(userId: userId);

  @override
  Future<void> updateProfile(UserProfileModel profile) =>
      _dataSource.saveProfile(profile);

  @override
  Future<String> uploadProfileImage(File image) =>
      _dataSource.uploadProfileImage(image);

  @override
  Future<ProfileProjectsData> getUserProjects({String? userId}) =>
      _dataSource.getUserProjects(userId: userId);
}
