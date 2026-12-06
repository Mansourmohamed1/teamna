import 'package:injectable/injectable.dart';
import 'package:t2mna/features/Explore/domain/entities/explore_project_entity.dart';
import 'package:t2mna/features/Explore/domain/repositories/explore_repository.dart';

@lazySingleton
class GetExploreProjectsUseCase {
  final ExploreRepositoryInterface repository;

  GetExploreProjectsUseCase(this.repository);

  Stream<List<ExploreProjectEntity>> call() {
    return repository.watchExploreProjects();
  }
}
