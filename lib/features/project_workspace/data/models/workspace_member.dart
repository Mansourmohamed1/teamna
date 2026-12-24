import 'package:t2mna/features/profile/data/models/user_profile_model.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';

class ProjectMemberProfile {
  const ProjectMemberProfile({
    required this.membership,
    required this.userId,
    this.profile,
    this.leadershipRole = WorkspaceLeadershipRole.member,
    this.permissions = const {},
  });

  final ProjectMemberModel membership;
  final String userId;
  final UserProfileModel? profile;
  final WorkspaceLeadershipRole leadershipRole;
  final Map<String, bool> permissions;

  String get displayName {
    final name = profile?.fullName.trim() ?? '';
    return name.isEmpty ? 'Project member' : name;
  }

  String get subtitle {
    final profileRole = profile?.roleAndCity.trim() ?? '';
    return profileRole.isEmpty ? membership.role : profileRole;
  }

  bool get isLeader => leadershipRole == WorkspaceLeadershipRole.leader;
  bool get isCoLeader => leadershipRole == WorkspaceLeadershipRole.coLeader;

  factory ProjectMemberProfile.fromFirestore({
    required String userId,
    required Map<String, dynamic> membership,
    UserProfileModel? profile,
  }) {
    final rawLeadership = (membership['leadershipRole'] ?? '').toString();
    final legacyRole = (membership['role'] ?? '').toString().toLowerCase();
    final leadershipRole = WorkspaceLeadershipRole.values.firstWhere(
      (role) => role.name == rawLeadership,
      orElse: () => legacyRole == 'leader'
          ? WorkspaceLeadershipRole.leader
          : WorkspaceLeadershipRole.member,
    );
    final rawPermissions = Map<String, dynamic>.from(
      membership['permissions'] ?? const <String, dynamic>{},
    );
    return ProjectMemberProfile(
      userId: userId,
      membership: ProjectMemberModel.fromMap({
        ...membership,
        'userId': membership['userId'] ?? userId,
      }),
      profile: profile,
      leadershipRole: leadershipRole,
      permissions: rawPermissions.map(
        (key, value) => MapEntry(key, value == true),
      ),
    );
  }
}

enum WorkspaceLeadershipRole { leader, coLeader, member }

enum WorkspacePermission {
  manageApplications,
  createTasks,
  assignTasks,
  manageTasks,
  manageMembers,
  manageRoles,
  manageRecruitment,
  inviteMembers,
  editProject,
  createMeetings,
  manageMeetings,
}
