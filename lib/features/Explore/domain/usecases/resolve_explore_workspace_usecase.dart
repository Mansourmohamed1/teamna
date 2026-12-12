import 'package:injectable/injectable.dart';
import 'package:t2mna/features/Explore/domain/repositories/explore_repository.dart';
import 'package:t2mna/features/home/domain/entities/home_summary_entity.dart';

@lazySingleton
class ResolveExploreWorkspaceUseCase {
  final ExploreRepositoryInterface repository;

  ResolveExploreWorkspaceUseCase(this.repository);

  Future<ApplicationWorkspaceResolution> call(String projectId) {
    return repository.resolveProjectWorkspace(projectId);
  }
}
