import 'package:t2mna/features/Explore/domain/entities/pplication_entity.dart';

import '../entities/explore_project_entity.dart';

abstract class ExploreRepositoryInterface {
  Stream<List<ExploreProjectEntity>> watchExploreProjects();
  Future<void> submitApplication(ApplicationEntity application);
}
