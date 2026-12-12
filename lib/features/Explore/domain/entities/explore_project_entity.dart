import 'package:equatable/equatable.dart';

enum ExploreCtaAction {
  manageProject,
  openWorkspace,
  applicationPending,
  applicationReviewed,
  applicationsClosed,
  applyNow,
}

class ExploreRoleEntity extends Equatable {
  final String title;
  final String commitment;
  final bool filled;
  final String subtitle;
  final int totalSeats;
  final int filledSeats;

  const ExploreRoleEntity({
    required this.title,
    required this.commitment,
    this.filled = false,
    this.subtitle = '',
    this.totalSeats = 1,
    this.filledSeats = 0,
  });

  int get remainingSeats {
    if (filled) return 0;
    if (totalSeats <= 0) return 1;
    return (totalSeats - filledSeats).clamp(0, totalSeats);
  }

  @override
  List<Object?> get props => [
    title,
    commitment,
    filled,
    subtitle,
    totalSeats,
    filledSeats,
  ];
}

class ExploreTeamMemberEntity extends Equatable {
  const ExploreTeamMemberEntity({
    required this.userId,
    required this.displayName,
    required this.initials,
    required this.role,
    this.leadershipRole = 'member',
    this.photoUrl,
    this.isVerified = false,
  });

  final String userId;
  final String displayName;
  final String initials;
  final String role;
  final String leadershipRole;
  final String? photoUrl;
  final bool isVerified;

  bool get isLeader =>
      leadershipRole == 'leader' || role.trim().toLowerCase() == 'leader';
  bool get isCoLeader => leadershipRole == 'coLeader';

  @override
  List<Object?> get props => [
    userId,
    displayName,
    initials,
    role,
    leadershipRole,
    photoUrl,
    isVerified,
  ];
}

class ExploreProjectEntity extends Equatable {
  final String id;
  final String ownerId;
  final String title;
  final String description;
  final String category;
  final String age;
  final String match;
  final int matchScore;
  final List<String> roles;
  final List<String> stack;
  final List<ExploreRoleEntity> openRoles;
  final String leader;
  final String? leaderPhotoUrl;
  final String leaderRole;
  final bool verified;
  final int members;
  final int totalMembers;
  final String commitment;
  final String stage;
  final bool isRemote;
  final String? imageUrl;
  final String status;
  final DateTime? createdAt;
  final int? weeklyHours;
  final int? durationWeeks;
  final String terms;
  final bool requireExitHandoff;
  final bool acceptingApplications;
  final bool hasExplicitSeatLimit;
  final int? openSeatsCount;
  final bool isCurrentUserMember;
  final String? userApplicationId;
  final String? userApplicationStatus;
  final String? userApplicationRole;
  final List<ExploreTeamMemberEntity> teamMembers;

  const ExploreProjectEntity({
    required this.id,
    this.ownerId = '',
    required this.title,
    required this.description,
    required this.category,
    this.age = 'New',
    this.match = '',
    this.matchScore = 0,
    this.roles = const [],
    this.stack = const [],
    this.openRoles = const [],
    this.leader = 'Project Leader',
    this.leaderPhotoUrl,
    this.leaderRole = '',
    this.verified = false,
    this.members = 1,
    this.totalMembers = 1,
    this.commitment = '5–10h/w',
    this.stage = 'Building',
    this.isRemote = true,
    this.imageUrl,
    this.status = 'published',
    this.createdAt,
    this.weeklyHours,
    this.durationWeeks,
    this.terms = '',
    this.requireExitHandoff = true,
    this.acceptingApplications = true,
    this.hasExplicitSeatLimit = false,
    this.openSeatsCount,
    this.isCurrentUserMember = false,
    this.userApplicationId,
    this.userApplicationStatus,
    this.userApplicationRole,
    this.teamMembers = const [],
  });

  int get resolvedOpenSeats {
    if (openSeatsCount != null) return openSeatsCount!.clamp(0, 999);
    return openRoles.fold<int>(0, (sum, role) => sum + role.remainingSeats);
  }

  bool get isOpenForApplications {
    if (status.trim().toLowerCase() != 'published') return false;
    if (!acceptingApplications) return false;
    if (hasExplicitSeatLimit && resolvedOpenSeats <= 0) return false;
    if (openRoles.isNotEmpty && openRoles.every((r) => r.filled)) return false;
    return true;
  }

  bool isEligibleForFeatured(String currentUserId) {
    if (!isOpenForApplications) return false;
    final cleanUid = currentUserId.trim();
    if (cleanUid.isNotEmpty && ownerId == cleanUid) return false;
    if (isCurrentUserMember) return false;
    if ((userApplicationStatus ?? '').trim().isNotEmpty) return false;
    return true;
  }

  ExploreCtaAction resolveCtaAction(String currentUserId) {
    final cleanUid = currentUserId.trim();
    if (cleanUid.isNotEmpty && ownerId == cleanUid) {
      return ExploreCtaAction.manageProject;
    }
    if (isCurrentUserMember) {
      return ExploreCtaAction.openWorkspace;
    }
    final normalizedApp = (userApplicationStatus ?? '').trim().toLowerCase();
    if (normalizedApp == 'accepted') {
      return ExploreCtaAction.openWorkspace;
    }
    if (normalizedApp == 'pending') {
      return ExploreCtaAction.applicationPending;
    }
    if (normalizedApp.isNotEmpty) {
      return ExploreCtaAction.applicationReviewed;
    }
    if (!isOpenForApplications) {
      return ExploreCtaAction.applicationsClosed;
    }
    return ExploreCtaAction.applyNow;
  }

  @override
  List<Object?> get props => [
    id,
    ownerId,
    title,
    description,
    category,
    age,
    match,
    matchScore,
    roles,
    stack,
    openRoles,
    leader,
    leaderPhotoUrl,
    leaderRole,
    verified,
    members,
    totalMembers,
    commitment,
    stage,
    isRemote,
    imageUrl,
    status,
    createdAt,
    weeklyHours,
    durationWeeks,
    terms,
    requireExitHandoff,
    acceptingApplications,
    hasExplicitSeatLimit,
    openSeatsCount,
    isCurrentUserMember,
    userApplicationId,
    userApplicationStatus,
    userApplicationRole,
    teamMembers,
  ];
}
