import 'package:injectable/injectable.dart';
import 'package:t2mna/features/home/domain/repositories/home_repository_interface.dart';

@injectable
class PublishDraftUseCase {
  final HomeRepositoryInterface repository;

  PublishDraftUseCase(this.repository);

  Future<void> call(String projectId) => repository.publishDraft(projectId);
}
