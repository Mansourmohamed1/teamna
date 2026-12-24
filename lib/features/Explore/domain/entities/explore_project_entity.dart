import 'package:equatable/equatable.dart';
import 'package:t2mna/core/shared/recruitment_window.dart';
import 'package:t2mna/features/create_team/domain/entities/tech_catalog_entity.dart';

enum ExploreCtaAction {
  manageProject,
  openWorkspace,
  applicationPending,
  applicationReviewed,
  applicationsClosed,
  applyNow,
}

class ExploreRoleEntity extends Equatable {
  final String? id;
  final bool hasPersistedDocument;
  final String title;
  final String commitment;
  final bool filled;
  final String subtitle;
  final int totalSeats;
  final int filledSeats;
  final List<ProjectSkillRequirement> skills;

  const ExploreRoleEntity({
    this.id,
    this.hasPersistedDocument = false,
    required this.title,
    required this.commitment,
    this.filled = false,
    this.subtitle = '',
    this.totalSeats = 1,
    this.filledSeats = 0,
    this.skills = const [],
  });

  int get remainingSeats {
    if (filled) return 0;
    if (totalSeats <= 0) return 1;
    return (totalSeats - filledSeats).clamp(0, totalSeats);
  }

  static List<ProjectSkillRequirement> parseSkills(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .where((item) => item != null)
        .map(ProjectSkillRequirement.fromDynamic)
        .where((skill) => skill.name.isNotEmpty)
        .toList();
  }

  @override
  List<Object?> get props => [
    id,
    hasPersistedDocument,
    title,
    commitment,
    filled,
    subtitle,
    totalSeats,
    filledSeats,
    skills,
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
  final DateTime? recruitmentOpensAt;
  final DateTime? recruitmentDeadline;
  final String recruitmentStatus;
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
    this.recruitmentOpensAt,
    this.recruitmentDeadline,
    this.recruitmentStatus = 'open',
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
    // Active projects remain eligible for recruitment while they have open
    // seats. Firestore's application rules accept both lifecycle states; keep
    // the Explore CTA and featured lists aligned with that trusted boundary.
    final lifecycleStatus = status.trim().toLowerCase();
    if (lifecycleStatus != 'published' && lifecycleStatus != 'active') {
      return false;
    }
    if (!acceptingApplications) return false;
    if (RecruitmentWindow(
          opensAt: recruitmentOpensAt,
          closesAt: recruitmentDeadline,
        ).stateAt(
          DateTime.now(),
          closed: recruitmentStatus.toLowerCase() != 'open',
        ) !=
        RecruitmentWindowState.open) {
      return false;
    }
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
    recruitmentOpensAt,
    recruitmentDeadline,
    recruitmentStatus,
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
