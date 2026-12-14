import 'package:equatable/equatable.dart';

class ProfileProjectEntity extends Equatable {
  const ProfileProjectEntity({
    required this.id,
    required this.title,
    required this.description,
    required this.domain,
    required this.status,
    this.coverImageUrl,
    this.activeMembers = 1,
    this.totalOpenSeats = 0,
    this.attachmentCount = 0,
    this.isOwner = false,
    this.isActiveMember = true,
    this.userRole = 'member',
    this.createdAt,
  });

  final String id;
  final String title;
  final String description;
  final String domain;
  final String status;
  final String? coverImageUrl;
  final int activeMembers;
  final int totalOpenSeats;
  final int attachmentCount;
  final bool isOwner;
  final bool isActiveMember;
  final String userRole;
  final DateTime? createdAt;

  bool get isCompleted => status.trim().toLowerCase() == 'completed';
  bool get isArchived => status.trim().toLowerCase() == 'archived';
  bool get isDraft => status.trim().toLowerCase() == 'draft';

  @override
  List<Object?> get props => [
        id,
        title,
        description,
        domain,
        status,
        coverImageUrl,
        activeMembers,
        totalOpenSeats,
        attachmentCount,
        isOwner,
        isActiveMember,
        userRole,
        createdAt,
      ];
}

class ProfileProjectStats extends Equatable {
  const ProfileProjectStats({
    this.totalProjects = 0,
    this.activeProjects = 0,
    this.completedProjects = 0,
  });

  final int totalProjects;
  final int activeProjects;
  final int completedProjects;

  @override
  List<Object?> get props => [totalProjects, activeProjects, completedProjects];
}

class ProfileProjectsData extends Equatable {
  const ProfileProjectsData({
    this.projects = const [],
    this.stats = const ProfileProjectStats(),
  });

  final List<ProfileProjectEntity> projects;
  final ProfileProjectStats stats;

  @override
  List<Object?> get props => [projects, stats];
}
