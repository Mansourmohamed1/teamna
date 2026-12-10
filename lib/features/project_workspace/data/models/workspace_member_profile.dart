import 'package:equatable/equatable.dart';
import 'package:t2mna/features/profile/data/models/user_profile_model.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';

class WorkspaceMemberProfile extends Equatable {
  final String userId;
  final String projectRole;
  final DateTime? joinedAt;
  final String fullName;
  final String initials;
  final String? photoUrl;
  final bool isVerified;
  final String trackTag;

  const WorkspaceMemberProfile({
    required this.userId,
    required this.projectRole,
    this.joinedAt,
    this.fullName = '',
    this.initials = '',
    this.photoUrl,
    this.isVerified = false,
    this.trackTag = '',
  });

  factory WorkspaceMemberProfile.fromMemberAndUser({
    required ProjectMemberModel member,
    UserProfileModel? userProfile,
  }) {
    final name = userProfile?.fullName.trim() ?? '';
    final profileInitials = userProfile?.initials.trim() ?? '';
    return WorkspaceMemberProfile(
      userId: member.userId,
      projectRole: member.role,
      joinedAt: member.joinedAt,
      fullName: name,
      initials: profileInitials.isNotEmpty
          ? profileInitials
          : _initialsFromRoleOrId(name, member.role),
      photoUrl: userProfile?.photoUrl,
      isVerified: userProfile?.isVerified ?? false,
      trackTag: userProfile?.trackTag ?? '',
    );
  }

  String? get resolvedName =>
      fullName.trim().isNotEmpty ? fullName.trim() : null;

  String get displayName {
    if (fullName.trim().isNotEmpty) return fullName.trim();
    if (projectRole.trim().isNotEmpty) return formattedRole;
    return 'Team Member';
  }

  String get formattedRole {
    final trimmed = projectRole.trim();
    if (trimmed.isEmpty) return 'Member';
    if (trimmed.toLowerCase() == 'leader') return 'Leader';
    return trimmed
        .split(RegExp(r'[\s_]+'))
        .where((part) => part.isNotEmpty)
        .map(
          (part) =>
              '${part[0].toUpperCase()}${part.substring(1).toLowerCase()}',
        )
        .join(' ');
  }

  bool get isLeader => projectRole.trim().toLowerCase() == 'leader';

  static String _initialsFromRoleOrId(String name, String role) {
    final source = name.trim().isNotEmpty ? name.trim() : role.trim();
    if (source.isEmpty) return 'TM';
    final parts = source
        .split(RegExp(r'[\s_]+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'TM';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  List<Object?> get props => [
    userId,
    projectRole,
    joinedAt,
    fullName,
    initials,
    photoUrl,
    isVerified,
    trackTag,
  ];
}
