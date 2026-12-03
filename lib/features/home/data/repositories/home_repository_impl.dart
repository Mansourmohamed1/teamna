import 'package:injectable/injectable.dart';
import 'package:t2mna/features/home/domain/repositories/home_repository_interface.dart';
import '../../domain/entities/home_summary_entity.dart';
import '../datasources/home_remote_datasource.dart';

@Injectable(as: HomeRepositoryInterface)
class HomeRepositoryImpl implements HomeRepositoryInterface {
  final HomeRemoteDataSource remoteDataSource;

  HomeRepositoryImpl(this.remoteDataSource);

  @override
  Stream<HomeSummaryEntity> watchHomeData() {
    return remoteDataSource.watchHomeData();
  }

  @override
  Future<void> publishDraft(String projectId) {
    return remoteDataSource.publishDraft(projectId);
  }
}