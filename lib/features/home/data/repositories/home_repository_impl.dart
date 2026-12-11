import 'package:injectable/injectable.dart';
import 'package:t2mna/features/home/data/datasources/home_remote_datasource.dart';
import 'package:t2mna/features/home/domain/entities/home_summary_entity.dart';
import 'package:t2mna/features/home/domain/repositories/home_repository_interface.dart';

@Injectable(as: HomeRepositoryInterface)
class HomeRepositoryImpl implements HomeRepositoryInterface {
  final HomeRemoteDataSource remoteDataSource;

  HomeRepositoryImpl(this.remoteDataSource);

  @override
  Stream<HomeSummaryEntity> watchHomeData() {
    return remoteDataSource.watchHomeData();
  }

  @override
  Stream<HomeApplicationItem?> watchApplication(String applicationId) {
    return remoteDataSource.watchApplication(applicationId);
  }

  @override
  Future<ApplicationWorkspaceResolution> resolveApplicationWorkspace(
    String projectId,
  ) {
    return remoteDataSource.resolveApplicationWorkspace(projectId);
  }

  @override
  Future<void> publishDraft(String projectId) {
    return remoteDataSource.publishDraft(projectId);
  }
}
