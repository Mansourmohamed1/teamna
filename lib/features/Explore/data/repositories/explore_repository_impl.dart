import 'package:injectable/injectable.dart';
import 'package:t2mna/features/Explore/data/datasources/explore_remote_datasource.dart';
import 'package:t2mna/features/Explore/data/models/application_model.dart';
import 'package:t2mna/features/Explore/domain/entities/explore_project_entity.dart';
import 'package:t2mna/features/Explore/domain/entities/pplication_entity.dart';
import 'package:t2mna/features/Explore/domain/repositories/explore_repository.dart';


@LazySingleton(as: ExploreRepositoryInterface)
class ExploreRepositoryImpl implements ExploreRepositoryInterface {
  final ExploreRemoteDataSource remoteDataSource;

  ExploreRepositoryImpl(this.remoteDataSource);

  @override
  Stream<List<ExploreProjectEntity>> watchExploreProjects() {
    return remoteDataSource.watchPublishedProjects();
  }

  @override
  Future<void> submitApplication(ApplicationEntity application) {
    return remoteDataSource.submitApplication(
      ApplicationModel.fromEntity(application),
    );
  }
}
