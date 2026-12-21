import 'package:injectable/injectable.dart';
import 'package:t2mna/features/Explore/data/datasources/explore_remote_datasource.dart';
import 'package:t2mna/features/Explore/data/models/application_model.dart';
import 'package:t2mna/features/Explore/domain/entities/explore_project_entity.dart';
import 'package:t2mna/features/Explore/domain/entities/pplication_entity.dart';
import 'package:t2mna/features/Explore/domain/repositories/explore_repository.dart';
import 'package:t2mna/features/home/domain/entities/home_summary_entity.dart';

@LazySingleton(as: ExploreRepositoryInterface)
class ExploreRepositoryImpl implements ExploreRepositoryInterface {
  final ExploreRemoteDataSource remoteDataSource;

  ExploreRepositoryImpl(this.remoteDataSource);

  @override
  Stream<List<ExploreProjectEntity>> watchExploreProjects() {
    return remoteDataSource.watchPublishedProjects();
  }

  @override
  Future<List<ExploreProjectEntity>> fetchMoreProjects({
    required String lastProjectId,
    int limit = 20,
  }) {
    return remoteDataSource.fetchMorePublishedProjects(
      lastProjectId: lastProjectId,
      limit: limit,
    );
  }

  @override
  Stream<ExploreProjectEntity?> watchProjectDetails(String projectId) {
    return remoteDataSource.watchProjectDetails(projectId);
  }

  @override
  Future<void> submitApplication(ApplicationEntity application) {
    return remoteDataSource.submitApplication(
      ApplicationModel.fromEntity(application),
    );
  }

  @override
  Future<ApplicationWorkspaceResolution> resolveProjectWorkspace(
    String projectId,
  ) {
    return remoteDataSource.resolveProjectWorkspace(projectId);
  }
}
