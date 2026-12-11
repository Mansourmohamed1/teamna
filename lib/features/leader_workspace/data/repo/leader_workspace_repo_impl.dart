
import 'package:t2mna/features/leader_workspace/data/datasource/leader_workspace_remote_datasources.dart';
import 'package:t2mna/features/leader_workspace/data/models/applicant_model.dart';
import 'package:t2mna/features/leader_workspace/domain/repo/leader_workspace_repo.dart';
import 'package:t2mna/features/profile/data/models/user_profile_model.dart';

class LeaderWorkspaceRepoImpl implements LeaderWorkspaceRepo {
  final LeaderWorkspaceRemoteDataSource remoteDataSource;

  LeaderWorkspaceRepoImpl({
    LeaderWorkspaceRemoteDataSource? remoteDataSource,
  }) : remoteDataSource =
            remoteDataSource ?? LeaderWorkspaceRemoteDataSourceImpl();

  @override
  Stream<List<ProjectApplicationModel>> getApplications({
    required String projectId,
  }) {
    return remoteDataSource.getApplications(
      projectId: projectId,
    );
  }

  @override
  Stream<UserProfileModel> getUserProfile({required String userId}) {
    return remoteDataSource.getUserProfile(userId: userId);
  }
  @override
  Future<void> decideApplication({
    required String applicationId,
    required bool accepted,
    String? actorId,
  }) {
    return remoteDataSource.decideApplication(
      applicationId: applicationId,
      accepted: accepted,
      actorId: actorId,
    );
  }

}
