
import 'package:t2mna/features/leader_workspace/data/models/applicant_model.dart';

abstract class LeaderWorkspaceRepo {
  Stream<List<ProjectApplicationModel>> getApplications({
    required String projectId,
  });
}
