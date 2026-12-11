
import 'package:t2mna/features/leader_workspace/data/models/applicant_model.dart';
import 'package:t2mna/features/profile/data/models/user_profile_model.dart';

abstract class LeaderWorkspaceRepo {
  Stream<List<ProjectApplicationModel>> getApplications({
    required String projectId,
  });
  Stream<UserProfileModel> getUserProfile({required String userId});
  Future<void> decideApplication({
    required String applicationId,
    required bool accepted,
    String? actorId,
  });
}
