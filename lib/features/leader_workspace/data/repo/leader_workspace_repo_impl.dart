
import 'package:t2mna/features/leader_workspace/data/datasource/leader_workspace_remote_datasources.dart';
import 'package:t2mna/features/leader_workspace/data/models/applicant_model.dart';
import 'package:t2mna/features/leader_workspace/domain/repo/leader_workspace_repo.dart';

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
}
