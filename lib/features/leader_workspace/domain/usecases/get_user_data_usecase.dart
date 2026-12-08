
import 'package:t2mna/features/leader_workspace/domain/repo/leader_workspace_repo.dart';
import 'package:t2mna/features/profile/data/models/user_profile_model.dart';

class GetUserProfileUseCase {
  final LeaderWorkspaceRepo repository;

  GetUserProfileUseCase(this.repository);

  Stream<UserProfileModel> call({
    required String userId,
  }) {
    return repository.getUserProfile(userId: userId);
  }
}
