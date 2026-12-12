import 'package:injectable/injectable.dart';
import 'package:t2mna/features/create_team/domain/entities/project_entity.dart';
import 'package:t2mna/features/create_team/domain/repositories/create_team_repository.dart';

@injectable
class SaveProjectUseCase {
  final CreateTeamRepositoryInterface repository;
  SaveProjectUseCase(this.repository);

  Future<ProjectEntity> call(
    ProjectEntity project, {
    String? localCoverImagePath,
    bool removeCoverImage = false,
    void Function(double progress)? onUploadProgress,
  }) => repository.saveProject(
    project,
    localCoverImagePath: localCoverImagePath,
    removeCoverImage: removeCoverImage,
    onUploadProgress: onUploadProgress,
  );
}
