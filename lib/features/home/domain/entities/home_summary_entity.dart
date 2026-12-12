import 'package:equatable/equatable.dart';
import 'package:t2mna/features/home/domain/entities/home_project_entity.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_handoff.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_task_model.dart';
import 'package:t2mna/features/task_management/data/models/project_task_model.dart';

enum HomeApplicationStatus { pending, accepted, rejected, other }

/// A deliberately small, public-only profile projection used on Home.
/// It must never contain contact details or any field a profile owner marks private.
class HomePersonRecommendation extends Equatable {
  const HomePersonRecommendation({
    required this.userId,
    required this.displayName,
    required this.initials,
    this.photoUrl,
    this.primaryRole = '',
    this.skills = const [],
    this.bio = '',
    this.experienceLevel = '',
    this.reason = '',
  });

  final String userId;
  final String displayName;
  final String initials;
  final String? photoUrl;
  final String primaryRole;
  final List<String> skills;
  final String bio;
  final String experienceLevel;
  final String reason;

  /// Returns the stored bio when present, or a local role-based fallback
  /// for display only (never persisted to the database).
  String get effectiveBio {
    final trimmed = bio.trim();
    if (trimmed.isNotEmpty) return trimmed;
    return bioFallbackForRole(primaryRole);
  }

  static String bioFallbackForRole(String role) {
    final normalized = role.trim().toLowerCase();
    if (normalized.contains('backend') || normalized.contains('back-end')) {
      return 'Builds powerful server-side solutions.';
    }
    if (normalized.contains('flutter') || normalized.contains('mobile')) {
      return 'Creates beautiful cross-platform applications.';
    }
    if (normalized.contains('ui') ||
        normalized.contains('ux') ||
        normalized.contains('design')) {
      return 'Designs intuitive digital experiences.';
    }
    if (normalized.contains('frontend') ||
        normalized.contains('front-end') ||
        normalized.contains('web')) {
      return 'Builds engaging user interfaces.';
    }
    if (normalized.contains('data') ||
        normalized.contains('ai') ||
        normalized.contains('ml')) {
      return 'Turns data into intelligent insights.';
    }
    if (normalized.contains('qa') || normalized.contains('test')) {
      return 'Ensures reliable, high-quality software.';
    }
    if (normalized.contains('devops') || normalized.contains('cloud')) {
      return 'Automates scalable cloud infrastructure.';
    }
    return 'Passionate about collaborating on meaningful projects.';
  }

  @override
  List<Object?> get props => [
    userId,
    displayName,
    initials,
    photoUrl,
    primaryRole,
    skills,
    bio,
    experienceLevel,
    reason,
  ];
}

class HomeProjectPreview extends Equatable {
  const HomeProjectPreview({
    required this.id,
    required this.projectName,
    this.problemStatement = '',
    this.domainId = '',
    this.status = '',
    this.techStack = const [],
    this.imageUrl,
    this.projectUrl,
  });

  final String id;
  final String projectName;
  final String problemStatement;
  final String domainId;
  final String status;
  final List<String> techStack;
  final String? imageUrl;
  final String? projectUrl;

  @override
  List<Object?> get props => [
    id,
    projectName,
    problemStatement,
    domainId,
    status,
    techStack,
    imageUrl,
    projectUrl,
  ];
}

class HomeApplicationItem extends Equatable {
  const HomeApplicationItem({
    required this.id,
    required this.projectId,
    required this.projectName,
    required this.roleTitle,
    required this.applicantId,
    required this.pitch,
    required this.portfolioLinks,
    required this.weeklyHours,
    required this.availableDays,
    required this.rawStatus,
    required this.status,
    this.projectDescription = '',
    this.projectDomain = '',
    this.projectStatus = '',
    this.projectTechStack = const [],
    this.projectImageUrl,
    this.projectUrl,
    this.createdAt,
    this.reviewedAt,
    this.leaderFeedback,
  });

  final String id;
  final String projectId;
  final String projectName;
  final String roleTitle;
  final String applicantId;
  final String pitch;
  final List<String> portfolioLinks;
  final String weeklyHours;
  final List<String> availableDays;
  final String rawStatus;
  final HomeApplicationStatus status;
  final String projectDescription;
  final String projectDomain;
  final String projectStatus;
  final List<String> projectTechStack;
  final String? projectImageUrl;
  final String? projectUrl;
  final DateTime? createdAt;
  final DateTime? reviewedAt;
  final String? leaderFeedback;

  DateTime? get latestRelevantUpdate => reviewedAt ?? createdAt;

  String get statusLabel {
    switch (status) {
      case HomeApplicationStatus.pending:
        return 'Pending';
      case HomeApplicationStatus.accepted:
        return 'Accepted';
      case HomeApplicationStatus.rejected:
        return 'Rejected';
      case HomeApplicationStatus.other:
        final clean = rawStatus.trim();
        if (clean.isEmpty) return 'Unknown';
        return clean
            .split(RegExp(r'[\s_-]+'))
            .where((part) => part.isNotEmpty)
            .map(
              (part) =>
                  '${part[0].toUpperCase()}${part.substring(1).toLowerCase()}',
            )
            .join(' ');
    }
  }

  String get statusExplanation {
    switch (status) {
      case HomeApplicationStatus.pending:
        return "Your application is waiting for the project leader's review.";
      case HomeApplicationStatus.accepted:
        return 'Congratulations! Your application was accepted. Your workspace is ready.';
      case HomeApplicationStatus.rejected:
        return 'Your application was reviewed. Explore other opportunities that match your skills.';
      case HomeApplicationStatus.other:
        return 'Current application status: $statusLabel.';
    }
  }

  String get formattedAvailability {
    final hours = weeklyHours.trim();
    final days = availableDays.where((d) => d.trim().isNotEmpty).toList();
    if (hours.isEmpty && days.isEmpty) return 'Not specified';
    if (hours.isNotEmpty && days.isEmpty) return '$hours/week';
    if (hours.isEmpty && days.isNotEmpty) return days.join(', ');
    return '$hours/week · ${days.join(', ')}';
  }

  HomeApplicationItem withProjectPreview(HomeProjectPreview? preview) {
    if (preview == null) return this;
    final resolvedName = preview.projectName.trim().isNotEmpty
        ? preview.projectName.trim()
        : projectName;
    return HomeApplicationItem(
      id: id,
      projectId: projectId,
      projectName: resolvedName,
      roleTitle: roleTitle,
      applicantId: applicantId,
      pitch: pitch,
      portfolioLinks: portfolioLinks,
      weeklyHours: weeklyHours,
      availableDays: availableDays,
      rawStatus: rawStatus,
      status: status,
      projectDescription: preview.problemStatement,
      projectDomain: preview.domainId,
      projectStatus: preview.status,
      projectTechStack: preview.techStack,
      projectImageUrl: preview.imageUrl,
      projectUrl: preview.projectUrl,
      createdAt: createdAt,
      reviewedAt: reviewedAt,
      leaderFeedback: leaderFeedback,
    );
  }

  static HomeApplicationStatus parseStatus(String raw) {
    switch (raw.trim().toLowerCase()) {
      case 'pending':
        return HomeApplicationStatus.pending;
      case 'accepted':
        return HomeApplicationStatus.accepted;
      case 'rejected':
        return HomeApplicationStatus.rejected;
      default:
        return HomeApplicationStatus.other;
    }
  }

  @override
  List<Object?> get props => [
    id,
    projectId,
    projectName,
    roleTitle,
    applicantId,
    pitch,
    portfolioLinks,
    weeklyHours,
    availableDays,
    rawStatus,
    status,
    projectDescription,
    projectDomain,
    projectStatus,
    projectTechStack,
    projectImageUrl,
    projectUrl,
    createdAt,
    reviewedAt,
    leaderFeedback,
  ];
}

class HomeApplicationStats extends Equatable {
  const HomeApplicationStats({
    this.total = 0,
    this.pending = 0,
    this.accepted = 0,
    this.rejected = 0,
    this.other = 0,
  });

  factory HomeApplicationStats.fromApplications(
    List<HomeApplicationItem> applications,
  ) {
    var pending = 0;
    var accepted = 0;
    var rejected = 0;
    var other = 0;
    for (final app in applications) {
      switch (app.status) {
        case HomeApplicationStatus.pending:
          pending++;
          break;
        case HomeApplicationStatus.accepted:
          accepted++;
          break;
        case HomeApplicationStatus.rejected:
          rejected++;
          break;
        case HomeApplicationStatus.other:
          other++;
          break;
      }
    }
    return HomeApplicationStats(
      total: applications.length,
      pending: pending,
      accepted: accepted,
      rejected: rejected,
      other: other,
    );
  }

  final int total;
  final int pending;
  final int accepted;
  final int rejected;
  final int other;

  @override
  List<Object?> get props => [total, pending, accepted, rejected, other];
}

class HomeWorkspacePulse extends Equatable {
  const HomeWorkspacePulse({
    this.activeProjectsCount = 0,
    this.openTasksCount = 0,
    this.completedTasksCount = 0,
    this.overdueTasksCount = 0,
    this.dueSoonTasksCount = 0,
    this.blockedTasksCount = 0,
  });

  final int activeProjectsCount;
  final int openTasksCount;
  final int completedTasksCount;
  final int overdueTasksCount;
  final int dueSoonTasksCount;
  final int blockedTasksCount;

  @override
  List<Object?> get props => [
    activeProjectsCount,
    openTasksCount,
    completedTasksCount,
    overdueTasksCount,
    dueSoonTasksCount,
    blockedTasksCount,
  ];
}

class HomeContinueProject extends Equatable {
  const HomeContinueProject({
    required this.workspace,
    required this.userRoleLabel,
    required this.isLeader,
    this.openTasksCount = 0,
    this.completedTasksCount = 0,
    this.overdueTasksCount = 0,
    this.dueSoonTasksCount = 0,
    this.pendingHandoffsCount = 0,
    this.latestActivityAt,
  });

  final ProjectWorkspaceModel workspace;
  final String userRoleLabel;
  final bool isLeader;
  final int openTasksCount;
  final int completedTasksCount;
  final int overdueTasksCount;
  final int dueSoonTasksCount;
  final int pendingHandoffsCount;
  final DateTime? latestActivityAt;

  int get totalTasksCount => openTasksCount + completedTasksCount;

  String get taskSummaryLabel {
    if (totalTasksCount == 0) {
      return 'No personal tasks assigned yet';
    }
    final parts = <String>[
      '$openTasksCount open',
      if (overdueTasksCount > 0) '$overdueTasksCount overdue',
      if (dueSoonTasksCount > 0 && overdueTasksCount == 0)
        '$dueSoonTasksCount due soon',
      '$completedTasksCount completed',
    ];
    return parts.join(' · ');
  }

  @override
  List<Object?> get props => [
    workspace,
    userRoleLabel,
    isLeader,
    openTasksCount,
    completedTasksCount,
    overdueTasksCount,
    dueSoonTasksCount,
    pendingHandoffsCount,
    latestActivityAt,
  ];
}

enum HomeNextActionType {
  overdueTask,
  pendingHandoff,
  acceptedApplication,
  dueSoonTask,
  blockedTask,
  rejectedApplication,
  draftProject,
}

enum HomeActionUrgency { critical, high, medium, normal }

class HomeNextActionItem extends Equatable {
  const HomeNextActionItem({
    required this.id,
    required this.type,
    required this.urgency,
    required this.title,
    required this.subtitle,
    required this.projectName,
    required this.badgeLabel,
    this.timestamp,
    this.applicationItem,
    this.projectWorkspace,
    this.isLeaderForProject = false,
    this.task,
    this.draftProject,
    this.openWorkspaceHandoffs = false,
  });

  final String id;
  final HomeNextActionType type;
  final HomeActionUrgency urgency;
  final String title;
  final String subtitle;
  final String projectName;
  final String badgeLabel;
  final DateTime? timestamp;
  final HomeApplicationItem? applicationItem;
  final ProjectWorkspaceModel? projectWorkspace;
  final bool isLeaderForProject;
  final ProjectTaskModel? task;
  final HomeProjectEntity? draftProject;
  final bool openWorkspaceHandoffs;

  @override
  List<Object?> get props => [
    id,
    type,
    urgency,
    title,
    subtitle,
    projectName,
    badgeLabel,
    timestamp,
    applicationItem,
    projectWorkspace,
    isLeaderForProject,
    task,
    draftProject,
    openWorkspaceHandoffs,
  ];
}

enum HomeActivityType {
  applicationSubmitted,
  applicationAccepted,
  applicationRejected,
  applicationUpdated,
  taskAssigned,
  taskInProgress,
  taskInReview,
  taskBlocked,
  taskCompleted,
  handoffReceived,
  handoffResponded,
}

class HomeActivityEvent extends Equatable {
  const HomeActivityEvent({
    required this.id,
    required this.type,
    required this.description,
    required this.projectName,
    required this.timestamp,
    this.actorName,
    this.applicationItem,
    this.projectWorkspace,
    this.isLeaderForProject = false,
    this.task,
    this.openWorkspaceHandoffs = false,
  });

  final String id;
  final HomeActivityType type;
  final String description;
  final String projectName;
  final DateTime timestamp;
  final String? actorName;
  final HomeApplicationItem? applicationItem;
  final ProjectWorkspaceModel? projectWorkspace;
  final bool isLeaderForProject;
  final ProjectTaskModel? task;
  final bool openWorkspaceHandoffs;

  @override
  List<Object?> get props => [
    id,
    type,
    description,
    projectName,
    timestamp,
    actorName,
    applicationItem,
    projectWorkspace,
    isLeaderForProject,
    task,
    openWorkspaceHandoffs,
  ];
}

class HomeSectionErrors extends Equatable {
  const HomeSectionErrors({
    this.featuredProjectsError,
    this.applicationsError,
    this.projectsError,
    this.tasksError,
    this.handoffsError,
  });

  final String? featuredProjectsError;
  final String? applicationsError;
  final String? projectsError;
  final String? tasksError;
  final String? handoffsError;

  bool get hasAnyError =>
      featuredProjectsError != null ||
      applicationsError != null ||
      projectsError != null ||
      tasksError != null ||
      handoffsError != null;

  @override
  List<Object?> get props => [
    featuredProjectsError,
    applicationsError,
    projectsError,
    tasksError,
    handoffsError,
  ];
}

enum WorkspaceAccessStatus {
  granted,
  membershipMissing,
  projectUnavailable,
  unauthenticated,
}

class ApplicationWorkspaceResolution extends Equatable {
  const ApplicationWorkspaceResolution({
    required this.status,
    this.project,
    this.isLeader = false,
    this.message,
  });

  final WorkspaceAccessStatus status;
  final ProjectWorkspaceModel? project;
  final bool isLeader;
  final String? message;

  @override
  List<Object?> get props => [status, project, isLeader, message];
}

class HomeSummaryEntity extends Equatable {
  const HomeSummaryEntity({
    this.isSignedIn = true,
    required this.userName,
    required this.userInitials,
    this.userPhotoUrl,
    required this.contextualSubtitle,
    this.featuredProjects = const [],
    required this.applications,
    required this.applicationStats,
    required this.workspacePulse,
    required this.whatsNextItems,
    required this.recentActivities,
    this.peopleRecommendations = const [],
    this.continueProject,
    this.activeProjects = const [],
    required this.draftProjects,
    this.sectionErrors = const HomeSectionErrors(),
  });

  final bool isSignedIn;
  final String userName;
  final String userInitials;
  final String? userPhotoUrl;
  final String contextualSubtitle;
  final List<HomeProjectEntity> featuredProjects;
  final List<HomeApplicationItem> applications;
  final HomeApplicationStats applicationStats;
  final HomeWorkspacePulse workspacePulse;
  final List<HomeNextActionItem> whatsNextItems;
  final List<HomeActivityEvent> recentActivities;
  final List<HomePersonRecommendation> peopleRecommendations;
  final HomeContinueProject? continueProject;
  final List<HomeContinueProject> activeProjects;
  final List<HomeProjectEntity> draftProjects;
  final HomeSectionErrors sectionErrors;

  bool get isCompletelyEmpty =>
      applications.isEmpty &&
      activeProjects.isEmpty &&
      draftProjects.isEmpty &&
      whatsNextItems.isEmpty &&
      recentActivities.isEmpty;

  static String greetingForHour(int hour) {
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  /// Computes a complete, deterministic [HomeSummaryEntity] from raw domain inputs.
  ///
  /// Kept pure so unit tests can verify application filtering, counts, task
  /// aggregation, archived task exclusion, urgency sorting, and activity building
  /// without requiring Firestore.
  factory HomeSummaryEntity.compose({
    bool isSignedIn = true,
    required String currentUserId,
    required String userName,
    required String userInitials,
    String? userPhotoUrl,
    required List<HomeApplicationItem> applications,
    required List<ProjectWorkspaceModel> memberProjects,
    required Map<String, List<ProjectTaskModel>> tasksByProject,
    required Map<String, List<WorkspaceHandoff>> handoffsByProject,
    required List<HomeProjectEntity> draftProjects,
    List<HomeProjectEntity> publishedProjects = const [],
    List<String> userStack = const [],
    List<HomePersonRecommendation> peopleRecommendations = const [],
    HomeSectionErrors sectionErrors = const HomeSectionErrors(),
    DateTime? now,
  }) {
    final referenceNow = now ?? DateTime.now();

    // Filter applications strictly to the authenticated user and sort by latest update.
    final scopedApplications =
        applications
            .where(
              (app) =>
                  currentUserId.isEmpty || app.applicantId == currentUserId,
            )
            .toList()
          ..sort((a, b) {
            final aTime =
                a.latestRelevantUpdate ??
                DateTime.fromMillisecondsSinceEpoch(0);
            final bTime =
                b.latestRelevantUpdate ??
                DateTime.fromMillisecondsSinceEpoch(0);
            return bTime.compareTo(aTime);
          });

    final appStats = HomeApplicationStats.fromApplications(scopedApplications);

    // Filter active projects (non-draft) where current user is a member or creator.
    final activeWorkspaces = memberProjects.where((project) {
      final status = project.status.trim().toLowerCase();
      if (status == 'draft') return false;
      if (currentUserId.isEmpty) return false;
      return project.createdByUserId == currentUserId ||
          project.members.containsKey(currentUserId);
    }).toList();

    // Aggregate personal tasks & build per-project Continue Working summaries.
    var totalOpenTasks = 0;
    var totalCompletedTasks = 0;
    var totalOverdueTasks = 0;
    var totalDueSoonTasks = 0;
    var totalBlockedTasks = 0;

    final continueCandidates = <HomeContinueProject>[];
    final nextActions = <HomeNextActionItem>[];
    final activities = <HomeActivityEvent>[];

    for (final project in activeWorkspaces) {
      final projectName = project.projectName.trim().isEmpty
          ? 'Untitled Project'
          : project.projectName.trim();
      final membership = project.members[currentUserId];
      final isLeader =
          project.createdByUserId == currentUserId ||
          membership?.role.trim().toLowerCase() == 'leader' ||
          membership?.leadershipRole == 'leader' ||
          membership?.leadershipRole == 'coLeader';

      final roleLabel = _resolveRoleLabel(
        project: project,
        membership: membership,
        currentUserId: currentUserId,
      );

      final rawTasks = tasksByProject[project.id] ?? const <ProjectTaskModel>[];
      // Strictly exclude archived tasks and tasks belonging to other users.
      final myActiveTasks = rawTasks.where((task) {
        if (task.isArchived) return false;
        if (task.projectId.isNotEmpty && task.projectId != project.id) {
          return false;
        }
        return task.assigneeId == currentUserId;
      }).toList();

      var projOpen = 0;
      var projCompleted = 0;
      var projOverdue = 0;
      var projDueSoon = 0;
      DateTime? latestTaskTime;

      for (final task in myActiveTasks) {
        final taskTime = task.updatedAt ?? task.createdAt;
        if (taskTime != null &&
            (latestTaskTime == null || taskTime.isAfter(latestTaskTime))) {
          latestTaskTime = taskTime;
        }

        final isDone = task.status == ProjectTaskStatus.done;
        if (isDone) {
          projCompleted++;
          totalCompletedTasks++;
        } else {
          projOpen++;
          totalOpenTasks++;
          if (task.status == ProjectTaskStatus.blocked) {
            totalBlockedTasks++;
          }
        }

        final wsTask = _toWorkspaceTask(task);
        if (wsTask.isOverdue(referenceNow)) {
          projOverdue++;
          totalOverdueTasks++;
          nextActions.add(
            HomeNextActionItem(
              id: 'overdue_${project.id}_${task.id}',
              type: HomeNextActionType.overdueTask,
              urgency: HomeActionUrgency.critical,
              title: task.title.isNotEmpty ? task.title : 'Overdue task',
              subtitle: '$projectName · Needs immediate attention',
              projectName: projectName,
              badgeLabel: _formatDueShort(task.dueDate!, referenceNow),
              timestamp: task.dueDate,
              projectWorkspace: project,
              isLeaderForProject: isLeader,
              task: task,
            ),
          );
        } else if (wsTask.isDueSoon(referenceNow)) {
          projDueSoon++;
          totalDueSoonTasks++;
          nextActions.add(
            HomeNextActionItem(
              id: 'duesoon_${project.id}_${task.id}',
              type: HomeNextActionType.dueSoonTask,
              urgency: HomeActionUrgency.medium,
              title: task.title.isNotEmpty ? task.title : 'Upcoming task',
              subtitle: '$projectName · Upcoming deadline',
              projectName: projectName,
              badgeLabel: _formatDueShort(task.dueDate!, referenceNow),
              timestamp: task.dueDate,
              projectWorkspace: project,
              isLeaderForProject: isLeader,
              task: task,
            ),
          );
        } else if (!isDone && task.status == ProjectTaskStatus.blocked) {
          nextActions.add(
            HomeNextActionItem(
              id: 'blocked_${project.id}_${task.id}',
              type: HomeNextActionType.blockedTask,
              urgency: HomeActionUrgency.medium,
              title: task.title.isNotEmpty ? task.title : 'Blocked task',
              subtitle: '$projectName · Task is blocked',
              projectName: projectName,
              badgeLabel: 'Blocked',
              timestamp: task.updatedAt ?? task.createdAt,
              projectWorkspace: project,
              isLeaderForProject: isLeader,
              task: task,
            ),
          );
        }

        // Real verifiable task activity events.
        final eventTime = task.updatedAt ?? task.createdAt;
        if (eventTime != null) {
          final isNewlyCreated =
              task.updatedAt == null ||
              (task.createdAt != null &&
                  task.updatedAt!.difference(task.createdAt!).abs().inSeconds <
                      2 &&
                  task.status == ProjectTaskStatus.todo);

          final HomeActivityType activityType;
          final String description;
          if (isNewlyCreated) {
            activityType = HomeActivityType.taskAssigned;
            description = 'Assigned task "${task.title}"';
          } else {
            switch (task.status) {
              case ProjectTaskStatus.done:
                activityType = HomeActivityType.taskCompleted;
                description = 'Completed "${task.title}"';
                break;
              case ProjectTaskStatus.blocked:
                activityType = HomeActivityType.taskBlocked;
                description = 'Marked "${task.title}" as blocked';
                break;
              case ProjectTaskStatus.inReview:
                activityType = HomeActivityType.taskInReview;
                description = 'Moved "${task.title}" to In Review';
                break;
              case ProjectTaskStatus.inProgress:
                activityType = HomeActivityType.taskInProgress;
                description = 'Started working on "${task.title}"';
                break;
              case ProjectTaskStatus.todo:
                activityType = HomeActivityType.taskAssigned;
                description = 'Updated "${task.title}"';
                break;
            }
          }

          activities.add(
            HomeActivityEvent(
              id: 'task_${project.id}_${task.id}',
              type: activityType,
              description: description,
              projectName: projectName,
              timestamp: eventTime,
              actorName: 'You',
              projectWorkspace: project,
              isLeaderForProject: isLeader,
              task: task,
            ),
          );
        }
      }

      // Handoffs involving the current user for this project.
      final projectHandoffs =
          handoffsByProject[project.id] ?? const <WorkspaceHandoff>[];
      var pendingIncomingHandoffs = 0;
      DateTime? latestHandoffTime;

      for (final handoff in projectHandoffs) {
        final involvesMe =
            handoff.receiverId == currentUserId ||
            handoff.initiatorId == currentUserId;
        if (!involvesMe) continue;

        final hTime =
            handoff.respondedAt ?? handoff.updatedAt ?? handoff.createdAt;
        if (hTime != null &&
            (latestHandoffTime == null || hTime.isAfter(latestHandoffTime))) {
          latestHandoffTime = hTime;
        }

        if (handoff.receiverId == currentUserId &&
            handoff.status == WorkspaceHandoffStatus.pending) {
          pendingIncomingHandoffs++;
          nextActions.add(
            HomeNextActionItem(
              id: 'handoff_${project.id}_${handoff.id}',
              type: HomeNextActionType.pendingHandoff,
              urgency: HomeActionUrgency.high,
              title: handoff.title.trim().isNotEmpty
                  ? handoff.title.trim()
                  : 'Pending handoff request',
              subtitle: '$projectName · Requires your response',
              projectName: projectName,
              badgeLabel: 'Handoff',
              timestamp: handoff.createdAt ?? handoff.updatedAt,
              projectWorkspace: project,
              isLeaderForProject: isLeader,
              openWorkspaceHandoffs: true,
            ),
          );
        }

        if (hTime != null) {
          final isPending = handoff.status == WorkspaceHandoffStatus.pending;
          final handoffTitle = handoff.title.trim().isNotEmpty
              ? handoff.title.trim()
              : 'Project handoff';
          activities.add(
            HomeActivityEvent(
              id: 'handoff_${project.id}_${handoff.id}',
              type: isPending
                  ? HomeActivityType.handoffReceived
                  : HomeActivityType.handoffResponded,
              description: isPending
                  ? 'Handoff requested: $handoffTitle'
                  : 'Handoff ${handoff.status.name}: $handoffTitle',
              projectName: projectName,
              timestamp: hTime,
              actorName: handoff.initiatorId == currentUserId ? 'You' : null,
              projectWorkspace: project,
              isLeaderForProject: isLeader,
              openWorkspaceHandoffs: true,
            ),
          );
        }
      }

      final latestActivity = _maxDate([
        latestTaskTime,
        latestHandoffTime,
        membership?.joinedAt,
        project.createdAt,
      ]);

      continueCandidates.add(
        HomeContinueProject(
          workspace: project,
          userRoleLabel: roleLabel,
          isLeader: isLeader,
          openTasksCount: projOpen,
          completedTasksCount: projCompleted,
          overdueTasksCount: projOverdue,
          dueSoonTasksCount: projDueSoon,
          pendingHandoffsCount: pendingIncomingHandoffs,
          latestActivityAt: latestActivity,
        ),
      );
    }

    // Add application-driven Next Actions and verifiable Activities.
    for (final app in scopedApplications) {
      if (app.createdAt != null) {
        activities.add(
          HomeActivityEvent(
            id: 'app_submit_${app.id}',
            type: HomeActivityType.applicationSubmitted,
            description: 'Applied for ${app.roleTitle}',
            projectName: app.projectName,
            timestamp: app.createdAt!,
            actorName: 'You',
            applicationItem: app,
          ),
        );
      }

      if (app.status != HomeApplicationStatus.pending &&
          app.reviewedAt != null) {
        final HomeActivityType type;
        final String desc;
        if (app.status == HomeApplicationStatus.accepted) {
          type = HomeActivityType.applicationAccepted;
          desc = 'Accepted for ${app.roleTitle}';
        } else if (app.status == HomeApplicationStatus.rejected) {
          type = HomeActivityType.applicationRejected;
          desc = 'Application not selected for ${app.roleTitle}';
        } else {
          type = HomeActivityType.applicationUpdated;
          desc = 'Application ${app.statusLabel} for ${app.roleTitle}';
        }
        activities.add(
          HomeActivityEvent(
            id: 'app_decision_${app.id}',
            type: type,
            description: desc,
            projectName: app.projectName,
            timestamp: app.reviewedAt!,
            actorName: 'Project Leader',
            applicationItem: app,
          ),
        );
      }

      if (app.status == HomeApplicationStatus.accepted) {
        final recentOrActive =
            app.reviewedAt == null ||
            referenceNow.difference(app.reviewedAt!).inDays <= 14;
        if (recentOrActive) {
          nextActions.add(
            HomeNextActionItem(
              id: 'app_accept_${app.id}',
              type: HomeNextActionType.acceptedApplication,
              urgency: HomeActionUrgency.high,
              title: 'Accepted to ${app.projectName}',
              subtitle: 'Role: ${app.roleTitle} · Ready to open workspace',
              projectName: app.projectName,
              badgeLabel: 'Accepted',
              timestamp: app.reviewedAt ?? app.createdAt,
              applicationItem: app,
            ),
          );
        }
      } else if (app.status == HomeApplicationStatus.rejected) {
        final recent =
            app.reviewedAt != null &&
            referenceNow.difference(app.reviewedAt!).inDays <= 7;
        if (recent) {
          nextActions.add(
            HomeNextActionItem(
              id: 'app_reject_${app.id}',
              type: HomeNextActionType.rejectedApplication,
              urgency: HomeActionUrgency.normal,
              title: 'Decision on ${app.projectName}',
              subtitle: 'Role: ${app.roleTitle} · View application details',
              projectName: app.projectName,
              badgeLabel: 'Reviewed',
              timestamp: app.reviewedAt,
              applicationItem: app,
            ),
          );
        }
      }
    }

    for (final draft in draftProjects) {
      nextActions.add(
        HomeNextActionItem(
          id: 'draft_${draft.id}',
          type: HomeNextActionType.draftProject,
          urgency: HomeActionUrgency.normal,
          title: 'Publish "${draft.projectName}"',
          subtitle: 'Draft project waiting to go live',
          projectName: draft.projectName,
          badgeLabel: 'Draft',
          draftProject: draft,
        ),
      );
    }

    // Sort Continue Working candidates by genuine relevance:
    // overdue/handoffs > open tasks > latest activity > name.
    continueCandidates.sort((a, b) {
      final aAttention = a.overdueTasksCount + a.pendingHandoffsCount;
      final bAttention = b.overdueTasksCount + b.pendingHandoffsCount;
      if (aAttention != bAttention) return bAttention.compareTo(aAttention);
      if (a.openTasksCount != b.openTasksCount) {
        return b.openTasksCount.compareTo(a.openTasksCount);
      }
      final aTime =
          a.latestActivityAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bTime =
          b.latestActivityAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final timeCmp = bTime.compareTo(aTime);
      if (timeCmp != 0) return timeCmp;
      return a.workspace.projectName.toLowerCase().compareTo(
        b.workspace.projectName.toLowerCase(),
      );
    });

    // Sort What's Next by urgency first, then timestamp.
    nextActions.sort((a, b) {
      final urgencyCmp = a.urgency.index.compareTo(b.urgency.index);
      if (urgencyCmp != 0) return urgencyCmp;
      final aTime = a.timestamp ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bTime = b.timestamp ?? DateTime.fromMillisecondsSinceEpoch(0);
      if (a.type == HomeNextActionType.overdueTask ||
          a.type == HomeNextActionType.dueSoonTask) {
        return aTime.compareTo(bTime);
      }
      return bTime.compareTo(aTime);
    });

    // Sort Recent Activity strictly newest first.
    activities.sort((a, b) => b.timestamp.compareTo(a.timestamp));

    final pulse = HomeWorkspacePulse(
      activeProjectsCount: activeWorkspaces.length,
      openTasksCount: totalOpenTasks,
      completedTasksCount: totalCompletedTasks,
      overdueTasksCount: totalOverdueTasks,
      dueSoonTasksCount: totalDueSoonTasks,
      blockedTasksCount: totalBlockedTasks,
    );

    final featured = selectFeaturedProjects(
      publishedProjects: publishedProjects,
      currentUserId: currentUserId,
      memberProjectIds: activeWorkspaces.map((p) => p.id).toSet(),
      appliedProjectIds: scopedApplications.map((a) => a.projectId).toSet(),
      userStack: userStack,
    );

    final subtitle = _buildContextualSubtitle(
      applications: scopedApplications,
      appStats: appStats,
      pulse: pulse,
      pendingHandoffsCount: continueCandidates.fold<int>(
        0,
        (sum, c) => sum + c.pendingHandoffsCount,
      ),
      hasFeaturedOpportunities: featured.isNotEmpty,
      now: referenceNow,
    );

    return HomeSummaryEntity(
      isSignedIn: isSignedIn,
      userName: userName,
      userInitials: userInitials,
      userPhotoUrl: userPhotoUrl,
      contextualSubtitle: subtitle,
      featuredProjects: featured,
      applications: scopedApplications,
      applicationStats: appStats,
      workspacePulse: pulse,
      whatsNextItems: nextActions,
      recentActivities: activities,
      peopleRecommendations: peopleRecommendations,
      continueProject: continueCandidates.isNotEmpty
          ? continueCandidates.first
          : null,
      activeProjects: continueCandidates,
      draftProjects: draftProjects,
      sectionErrors: sectionErrors,
    );
  }

  /// Selects up to [limit] real, eligible projects to feature on Home.
  ///
  /// Excludes projects created by [currentUserId], projects the user has
  /// already joined, projects the user has already applied to, and projects
  /// that are no longer accepting applications.
  static List<HomeProjectEntity> selectFeaturedProjects({
    required List<HomeProjectEntity> publishedProjects,
    required String currentUserId,
    required Set<String> memberProjectIds,
    required Set<String> appliedProjectIds,
    required List<String> userStack,
    int limit = 3,
  }) {
    final normalizedStack = userStack
        .map((s) => s.trim().toLowerCase())
        .where((s) => s.isNotEmpty)
        .toSet();

    final eligible = publishedProjects.where((project) {
      if (!project.isEligibleForRecommendation) return false;
      if (currentUserId.isNotEmpty && project.ownerId == currentUserId) {
        return false;
      }
      if (memberProjectIds.contains(project.id)) return false;
      if (appliedProjectIds.contains(project.id)) return false;
      return true;
    }).toList();

    eligible.sort((a, b) {
      final aMatches = normalizedStack.isEmpty
          ? 0
          : a.techStack
                .where((t) => normalizedStack.contains(t.trim().toLowerCase()))
                .length;
      final bMatches = normalizedStack.isEmpty
          ? 0
          : b.techStack
                .where((t) => normalizedStack.contains(t.trim().toLowerCase()))
                .length;
      if (aMatches != bMatches) return bMatches.compareTo(aMatches);
      if (a.totalOpenSeats != b.totalOpenSeats) {
        return b.totalOpenSeats.compareTo(a.totalOpenSeats);
      }
      return a.projectName.toLowerCase().compareTo(b.projectName.toLowerCase());
    });

    return eligible.take(limit).toList();
  }

  static String _buildContextualSubtitle({
    required List<HomeApplicationItem> applications,
    required HomeApplicationStats appStats,
    required HomeWorkspacePulse pulse,
    required int pendingHandoffsCount,
    required bool hasFeaturedOpportunities,
    required DateTime now,
  }) {
    if (pulse.overdueTasksCount > 0) {
      final noun = pulse.overdueTasksCount == 1 ? 'task is' : 'tasks are';
      return '${pulse.overdueTasksCount} $noun overdue and need attention.';
    }
    if (pendingHandoffsCount > 0) {
      final noun = pendingHandoffsCount == 1 ? 'handoff' : 'handoffs';
      return 'You have $pendingHandoffsCount pending $noun waiting for response.';
    }
    final hasRecentAcceptance = applications.any(
      (app) =>
          app.status == HomeApplicationStatus.accepted &&
          (app.reviewedAt == null ||
              now.difference(app.reviewedAt!).inDays <= 7),
    );
    if (hasRecentAcceptance) {
      return 'Congratulations! Your workspace is ready.';
    }
    final hasRecentDecision = applications.any(
      (app) =>
          app.status != HomeApplicationStatus.pending &&
          app.reviewedAt != null &&
          now.difference(app.reviewedAt!).inDays <= 7,
    );
    if (hasRecentDecision) {
      return 'Your application status has a recent update.';
    }
    if (pulse.dueSoonTasksCount > 0) {
      return 'You have an upcoming project deadline.';
    }
    if (appStats.pending > 0) {
      return 'You have applications waiting for updates.';
    }
    if (pulse.activeProjectsCount > 0) {
      return 'Your projects are moving forward.';
    }
    if (hasFeaturedOpportunities) {
      return 'Your next opportunity is waiting.';
    }
    return 'You are all caught up.';
  }

  static String _resolveRoleLabel({
    required ProjectWorkspaceModel project,
    required ProjectMemberModel? membership,
    required String currentUserId,
  }) {
    if (project.createdByUserId == currentUserId ||
        membership?.leadershipRole == 'leader' ||
        membership?.role.trim().toLowerCase() == 'leader') {
      return 'Leader';
    }
    if (membership?.leadershipRole == 'coLeader') {
      return 'Co-leader';
    }
    final raw = membership?.role.trim() ?? '';
    if (raw.isEmpty) return 'Member';
    return raw;
  }

  static WorkspaceTaskModel _toWorkspaceTask(ProjectTaskModel task) {
    final mappedStatus = switch (task.status) {
      ProjectTaskStatus.todo => WorkspaceTaskStatus.todo,
      ProjectTaskStatus.inProgress => WorkspaceTaskStatus.inProgress,
      ProjectTaskStatus.inReview => WorkspaceTaskStatus.inReview,
      ProjectTaskStatus.blocked => WorkspaceTaskStatus.blocked,
      ProjectTaskStatus.done => WorkspaceTaskStatus.done,
    };
    return WorkspaceTaskModel(
      id: task.id,
      projectId: task.projectId,
      title: task.title,
      status: mappedStatus,
      isArchived: task.isArchived,
      assigneeId: task.assigneeId ?? '',
      dueDate: task.dueDate,
      createdAt: task.createdAt,
      updatedAt: task.updatedAt,
    );
  }

  static String _formatDueShort(DateTime dueDate, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final dueDay = DateTime(dueDate.year, dueDate.month, dueDate.day);
    final diff = dueDay.difference(today).inDays;
    if (diff < 0) {
      final days = diff.abs();
      return days == 1 ? '1d overdue' : '${days}d overdue';
    }
    if (diff == 0) return 'Due today';
    if (diff == 1) return 'Due tomorrow';
    return 'Due in ${diff}d';
  }

  static DateTime? _maxDate(List<DateTime?> dates) {
    DateTime? latest;
    for (final d in dates) {
      if (d == null) continue;
      if (latest == null || d.isAfter(latest)) {
        latest = d;
      }
    }
    return latest;
  }

  @override
  List<Object?> get props => [
    isSignedIn,
    userName,
    userInitials,
    userPhotoUrl,
    contextualSubtitle,
    featuredProjects,
    applications,
    applicationStats,
    workspacePulse,
    whatsNextItems,
    recentActivities,
    continueProject,
    activeProjects,
    draftProjects,
    sectionErrors,
  ];
}
