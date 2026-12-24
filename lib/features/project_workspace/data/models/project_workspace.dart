import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:t2mna/core/shared/project_image_resolver.dart';
import 'package:t2mna/features/create_team/domain/entities/tech_catalog_entity.dart';

enum EffectiveRecruitmentState { scheduled, open, paused, closed }

class ProjectWorkspaceModel {
  final String id;
  final String projectName;
  final String projectUrl;
  final String problemStatement;
  final String domainId;
  final String status;
  final String recruitmentStatus;
  final bool acceptingApplications;
  final DateTime? recruitmentOpensAt;
  final DateTime? recruitmentDeadline;
  final bool allowFriendInvites;
  final List<String> selectedTrackIds;
  final List<Map<String, dynamic>> customTracks;
  final String? coverImageUrl;
  final String createdByUserId;
  final DateTime? createdAt;

  final List<String> techStack;

  final int totalOpenSeats;

  final ProjectCommitmentModel commitment;

  final Map<String, ProjectMemberModel> members;

  final Map<String, ProjectRequiredRoleModel> requiredRoles;

  const ProjectWorkspaceModel({
    required this.id,
    required this.projectName,
    required this.projectUrl,
    required this.problemStatement,
    required this.domainId,
    required this.status,
    this.recruitmentStatus = 'open',
    this.acceptingApplications = true,
    this.recruitmentOpensAt,
    this.recruitmentDeadline,
    this.allowFriendInvites = true,
    this.selectedTrackIds = const [],
    this.customTracks = const [],
    this.coverImageUrl,
    required this.createdByUserId,
    this.createdAt,
    required this.techStack,
    required this.totalOpenSeats,
    required this.commitment,
    required this.members,
    required this.requiredRoles,
  });

  factory ProjectWorkspaceModel.fromMap(Map<String, dynamic> map) {
    final membersMap = map['members'] as Map? ?? {};
    final rolesMap = map['requiredRoles'] as Map? ?? {};

    final rawStatus = (map['status'] ?? '').toString();
    final rawRecruitment = (map['recruitmentStatus'] ?? '').toString().trim();
    final acceptingApplications = map['acceptingApplications'] != false;
    final normalizedRecruitment = rawRecruitment.isNotEmpty
        ? rawRecruitment
        : ((rawStatus == 'published' || rawStatus == 'active') &&
                  acceptingApplications
              ? 'open'
              : 'closed');

    return ProjectWorkspaceModel(
      id: map['id'] ?? '',
      projectName: map['projectName'] ?? '',
      projectUrl: map['projectUrl'] ?? '',
      problemStatement: map['problemStatement'] ?? '',
      domainId: map['domainId'] ?? '',
      status: rawStatus,
      recruitmentStatus: normalizedRecruitment,
      acceptingApplications: acceptingApplications,
      recruitmentOpensAt: _parseDate(map['recruitmentOpensAt']),
      recruitmentDeadline: _parseDate(
        map['recruitmentDeadline'] ?? map['applicationDeadline'],
      ),
      allowFriendInvites: map['allowFriendInvites'] != false,
      selectedTrackIds: List<String>.from(map['selectedTrackIds'] ?? const []),
      customTracks: (map['customTracks'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList(),
      coverImageUrl: ProjectImageResolver.fromProjectFields(map),
      createdByUserId: map['createdByUserId'] ?? '',

      createdAt: _parseDate(map['createdAt']),

      techStack: List<String>.from(map['techStack'] ?? []),

      totalOpenSeats: map['totalOpenSeats'] ?? 0,

      commitment: ProjectCommitmentModel.fromMap(
        Map<String, dynamic>.from(map['commitment'] ?? {}),
      ),

      members: membersMap.map(
        (key, value) => MapEntry(
          key.toString(),
          ProjectMemberModel.fromMap(Map<String, dynamic>.from(value)),
        ),
      ),

      requiredRoles: rolesMap.map(
        (key, value) => MapEntry(
          key.toString(),
          ProjectRequiredRoleModel.fromMap(Map<String, dynamic>.from(value)),
        ),
      ),
    );
  }

  static DateTime? _parseDate(dynamic value) {
    if (value is Timestamp) return value.toDate().toUtc();
    if (value is DateTime) return value.toUtc();
    if (value is String) return DateTime.tryParse(value)?.toUtc();
    return null;
  }

  EffectiveRecruitmentState effectiveRecruitmentStateAt(DateTime nowUtc) {
    final s = status.toLowerCase().trim();
    if (const {
      'completed',
      'archived',
      'draft',
      'cancelled',
      'canceled',
    }.contains(s)) {
      return EffectiveRecruitmentState.closed;
    }
    final r = recruitmentStatus.toLowerCase();
    if (r == 'closed') return EffectiveRecruitmentState.closed;
    if (r == 'paused') return EffectiveRecruitmentState.paused;
    if (!acceptingApplications) return EffectiveRecruitmentState.closed;
    if (recruitmentDeadline != null &&
        !nowUtc.toUtc().isBefore(recruitmentDeadline!.toUtc())) {
      return EffectiveRecruitmentState.closed;
    }
    if (recruitmentOpensAt != null &&
        nowUtc.toUtc().isBefore(recruitmentOpensAt!.toUtc())) {
      return EffectiveRecruitmentState.scheduled;
    }
    return EffectiveRecruitmentState.open;
  }

  bool isAcceptingPublicApplicationsAt(DateTime nowUtc) {
    return effectiveRecruitmentStateAt(nowUtc) ==
            EffectiveRecruitmentState.open &&
        totalOpenSeats > 0;
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'projectName': projectName,
      'projectUrl': projectUrl,
      'problemStatement': problemStatement,
      'domainId': domainId,
      'status': status,
      'recruitmentStatus': recruitmentStatus,
      'acceptingApplications': acceptingApplications,
      if (recruitmentOpensAt != null)
        'recruitmentOpensAt': Timestamp.fromDate(recruitmentOpensAt!.toUtc()),
      if (recruitmentDeadline != null)
        'recruitmentDeadline': Timestamp.fromDate(recruitmentDeadline!.toUtc()),
      'allowFriendInvites': allowFriendInvites,
      if (selectedTrackIds.isNotEmpty) 'selectedTrackIds': selectedTrackIds,
      if (customTracks.isNotEmpty) 'customTracks': customTracks,
      if (coverImageUrl != null) 'coverImage': coverImageUrl,
      'createdByUserId': createdByUserId,
      'createdAt': createdAt == null ? null : Timestamp.fromDate(createdAt!),
      'techStack': techStack,
      'totalOpenSeats': totalOpenSeats,
      'commitment': commitment.toMap(),
      'members': members.map((key, value) => MapEntry(key, value.toMap())),
      'requiredRoles': requiredRoles.map(
        (key, value) => MapEntry(key, value.toMap()),
      ),
    };
  }
}

class ProjectCommitmentModel {
  final String durationType;
  final int durationWeeks;
  final bool requireExitHandoff;
  final String term;
  final int weeklyHours;

  const ProjectCommitmentModel({
    required this.durationType,
    required this.durationWeeks,
    required this.requireExitHandoff,
    required this.term,
    required this.weeklyHours,
  });

  factory ProjectCommitmentModel.fromMap(Map<String, dynamic> map) {
    return ProjectCommitmentModel(
      durationType: map['durationType'] ?? '',
      durationWeeks: map['durationWeeks'] ?? 0,
      requireExitHandoff: map['requireExitHandoff'] ?? false,
      term: map['term'] ?? '',
      weeklyHours: map['weeklyHours'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'durationType': durationType,
      'durationWeeks': durationWeeks,
      'requireExitHandoff': requireExitHandoff,
      'term': term,
      'weeklyHours': weeklyHours,
    };
  }
}

class ProjectRequiredRoleModel {
  final List<ProjectSkillRequirement> skills;
  final String category;
  final int filledSeats;
  final String subtitle;
  final String title;
  final int totalSeats;

  const ProjectRequiredRoleModel({
    this.skills = const [],
    required this.category,
    required this.filledSeats,
    required this.subtitle,
    required this.title,
    required this.totalSeats,
  });

  factory ProjectRequiredRoleModel.fromMap(Map<String, dynamic> map) {
    return ProjectRequiredRoleModel(
      skills: (map['skills'] is List ? map['skills'] as List : const [])
          .map(ProjectSkillRequirement.fromDynamic)
          .where((skill) => skill.name.isNotEmpty)
          .toList(),
      category: map['category'] ?? '',
      filledSeats: map['filledSeats'] ?? 0,
      subtitle: map['subtitle'] ?? '',
      title: map['title'] ?? '',
      totalSeats: map['totalSeats'] ?? 0,
    );
  }

  int get openSeats => totalSeats - filledSeats;

  Map<String, dynamic> toMap() {
    return {
      'category': category,
      'filledSeats': filledSeats,
      'subtitle': subtitle,
      'title': title,
      'totalSeats': totalSeats,
      if (skills.isNotEmpty) 'skills': skills.map((s) => s.toMap()).toList(),
    };
  }
}

class ProjectMemberModel {
  final String userId;
  final String role;
  final String? roleId;
  final DateTime? joinedAt;
  final String leadershipRole;
  final Map<String, bool> permissions;
  final String status;
  final bool isActive;

  const ProjectMemberModel({
    required this.userId,
    required this.role,
    this.roleId,
    this.joinedAt,
    this.leadershipRole = 'member',
    this.permissions = const {},
    this.status = 'active',
    this.isActive = true,
  });

  factory ProjectMemberModel.fromMap(Map<String, dynamic> map) {
    final date = map['joinedAt'];

    return ProjectMemberModel(
      userId: map['userId'] ?? '',
      role: map['role'] ?? '',
      roleId: (map['roleId'] ?? '').toString().trim().isEmpty
          ? null
          : map['roleId'].toString().trim(),
      leadershipRole:
          map['leadershipRole'] ??
          ((map['role'] ?? '').toString().toLowerCase() == 'leader'
              ? 'leader'
              : 'member'),
      permissions: Map<String, dynamic>.from(
        map['permissions'] ?? const <String, dynamic>{},
      ).map((key, value) => MapEntry(key, value == true)),
      status: (map['status'] ?? 'active').toString(),
      isActive: map['isActive'] != false,
      joinedAt: date is Timestamp
          ? date.toDate()
          : date is DateTime
          ? date
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'role': role,
      if (roleId?.trim().isNotEmpty == true) 'roleId': roleId!.trim(),
      'leadershipRole': leadershipRole,
      'permissions': permissions,
      'status': status,
      'isActive': isActive,
      'joinedAt': joinedAt == null ? null : Timestamp.fromDate(joinedAt!),
    };
  }
}

Future<ProjectWorkspaceModel?> getProject(String projectId) async {
  final doc = await FirebaseFirestore.instance
      .collection('projects')
      .doc(projectId)
      .get();

  if (!doc.exists || doc.data() == null) return null;

  return ProjectWorkspaceModel.fromMap({...doc.data()!, 'id': doc.id});
}

enum TaskStatus { todo, progress, blocked, done }

class CarpoolTask {
  final String title;
  final String category;
  final String owner;
  final String due;
  TaskStatus status;
  String reason;
  String note;

  CarpoolTask(
    this.title,
    this.category,
    this.owner,
    this.due,
    this.status,
    this.reason,
    this.note,
  );
}

class WorkspaceMember {
  final String initials;
  final String name;
  final String role;
  final String badge;
  final String status;
  final bool verified;
  final int avatarColorValue;

  const WorkspaceMember({
    required this.initials,
    required this.name,
    required this.role,
    this.badge = '',
    required this.status,
    required this.verified,
    required this.avatarColorValue,
  });
}
