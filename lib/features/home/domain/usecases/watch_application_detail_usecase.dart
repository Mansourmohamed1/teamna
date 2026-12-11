import 'package:injectable/injectable.dart';
import 'package:t2mna/features/home/domain/entities/home_summary_entity.dart';
import 'package:t2mna/features/home/domain/repositories/home_repository_interface.dart';

@injectable
class WatchApplicationDetailUseCase {
  const WatchApplicationDetailUseCase(this.repository);

  final HomeRepositoryInterface repository;

  Stream<HomeApplicationItem?> call(String applicationId) =>
      repository.watchApplication(applicationId);
}
