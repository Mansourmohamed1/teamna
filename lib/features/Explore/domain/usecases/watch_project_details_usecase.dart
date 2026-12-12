import 'package:injectable/injectable.dart';
import 'package:t2mna/features/Explore/domain/entities/explore_project_entity.dart';
import 'package:t2mna/features/Explore/domain/repositories/explore_repository.dart';

@lazySingleton
class WatchProjectDetailsUseCase {
  final ExploreRepositoryInterface repository;

  WatchProjectDetailsUseCase(this.repository);

  Stream<ExploreProjectEntity?> call(String projectId) {
    return repository.watchProjectDetails(projectId);
  }
}
