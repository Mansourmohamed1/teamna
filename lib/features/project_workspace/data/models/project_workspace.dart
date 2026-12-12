import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:t2mna/core/shared/project_image_resolver.dart';

class ProjectWorkspaceModel {
  final String id;
  final String projectName;
  final String projectUrl;
  final String problemStatement;
  final String domainId;
  final String status;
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

    return ProjectWorkspaceModel(
      id: map['id'] ?? '',
      projectName: map['projectName'] ?? '',
      projectUrl: map['projectUrl'] ?? '',
      problemStatement: map['problemStatement'] ?? '',
      domainId: map['domainId'] ?? '',
      status: map['status'] ?? '',
      coverImageUrl: ProjectImageResolver.sanitizeNetworkUrl(
        (map['coverImage'] ?? map['projectImage'] ?? map['imageUrl'])
            ?.toString(),
      ),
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
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'projectName': projectName,
      'projectUrl': projectUrl,
      'problemStatement': problemStatement,
      'domainId': domainId,
      'status': status,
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
  final String category;
  final int filledSeats;
  final String subtitle;
  final String title;
  final int totalSeats;

  const ProjectRequiredRoleModel({
    required this.category,
    required this.filledSeats,
    required this.subtitle,
    required this.title,
    required this.totalSeats,
  });

  factory ProjectRequiredRoleModel.fromMap(Map<String, dynamic> map) {
    return ProjectRequiredRoleModel(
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
    };
  }
}

class ProjectMemberModel {
  final String userId;
  final String role;
  final DateTime? joinedAt;
  final String leadershipRole;
  final Map<String, bool> permissions;

  const ProjectMemberModel({
    required this.userId,
    required this.role,
    this.joinedAt,
    this.leadershipRole = 'member',
    this.permissions = const {},
  });

  factory ProjectMemberModel.fromMap(Map<String, dynamic> map) {
    final date = map['joinedAt'];

    return ProjectMemberModel(
      userId: map['userId'] ?? '',
      role: map['role'] ?? '',
      leadershipRole:
          map['leadershipRole'] ??
          ((map['role'] ?? '').toString().toLowerCase() == 'leader'
              ? 'leader'
              : 'member'),
      permissions: Map<String, dynamic>.from(
        map['permissions'] ?? const <String, dynamic>{},
      ).map((key, value) => MapEntry(key, value == true)),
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
      'leadershipRole': leadershipRole,
      'permissions': permissions,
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
