import 'package:injectable/injectable.dart';
import 'package:t2mna/features/Explore/domain/entities/pplication_entity.dart';
import 'package:t2mna/features/Explore/domain/repositories/explore_repository.dart';

@lazySingleton
class SubmitApplicationUseCase {
  final ExploreRepositoryInterface repository;

  SubmitApplicationUseCase(this.repository);

  Future<void> call(ApplicationEntity application) {
    return repository.submitApplication(application);
  }
}
