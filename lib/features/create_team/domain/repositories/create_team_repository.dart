import 'package:t2mna/features/create_team/domain/entities/project_entity.dart';
import 'package:t2mna/features/create_team/domain/entities/team_option_data_entity.dart';

abstract class CreateTeamRepositoryInterface {
  Future<TeamOptionsDataEntity> getTeamOptions();
  Future<ProjectEntity> saveProject(
    ProjectEntity project, {
    String? localCoverImagePath,
    bool removeCoverImage = false,
    void Function(double progress)? onUploadProgress,
  });
}
