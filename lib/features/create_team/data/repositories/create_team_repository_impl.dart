import 'package:injectable/injectable.dart';
import 'package:t2mna/features/create_team/data/datasources/create_team_remote_datasource.dart';
import 'package:t2mna/features/create_team/data/models/project_model.dart';
import 'package:t2mna/features/create_team/domain/entities/project_entity.dart';
import 'package:t2mna/features/create_team/domain/entities/team_option_data_entity.dart';
import 'package:t2mna/features/create_team/domain/repositories/create_team_repository.dart';

@Injectable(as: CreateTeamRepositoryInterface)
class CreateTeamRepositoryImpl implements CreateTeamRepositoryInterface {
  final CreateTeamRemoteDataSource remoteDataSource;

  CreateTeamRepositoryImpl(this.remoteDataSource);

  @override
  Future<TeamOptionsDataEntity> getTeamOptions() {
    return remoteDataSource.getTeamOptions();
  }

  @override
  Future<ProjectEntity> saveProject(
    ProjectEntity project, {
    String? localCoverImagePath,
    bool removeCoverImage = false,
    void Function(double progress)? onUploadProgress,
  }) {
    return remoteDataSource.saveProject(
      ProjectModel.fromEntity(project),
      localCoverImagePath: localCoverImagePath,
      removeCoverImage: removeCoverImage,
      onUploadProgress: onUploadProgress,
    );
  }
}
