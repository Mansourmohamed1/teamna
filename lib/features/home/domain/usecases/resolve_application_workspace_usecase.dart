import 'package:injectable/injectable.dart';
import 'package:t2mna/features/home/domain/entities/home_summary_entity.dart';
import 'package:t2mna/features/home/domain/repositories/home_repository_interface.dart';

@injectable
class ResolveApplicationWorkspaceUseCase {
  const ResolveApplicationWorkspaceUseCase(this.repository);

  final HomeRepositoryInterface repository;

  Future<ApplicationWorkspaceResolution> call(String projectId) =>
      repository.resolveApplicationWorkspace(projectId);
}
