import 'package:t2mna/features/Explore/domain/entities/pplication_entity.dart';
import 'package:t2mna/features/home/domain/entities/home_summary_entity.dart';

import '../entities/explore_project_entity.dart';

abstract class ExploreRepositoryInterface {
  Stream<List<ExploreProjectEntity>> watchExploreProjects();
  Stream<ExploreProjectEntity?> watchProjectDetails(String projectId);
  Future<void> submitApplication(ApplicationEntity application);
  Future<ApplicationWorkspaceResolution> resolveProjectWorkspace(
    String projectId,
  );
}
