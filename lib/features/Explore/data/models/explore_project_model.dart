import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:t2mna/core/shared/project_image_resolver.dart';
import 'package:t2mna/features/Explore/domain/entities/explore_project_entity.dart';

class ExploreProjectModel extends ExploreProjectEntity {
  const ExploreProjectModel({
    required super.id,
    super.ownerId = '',
    required super.title,
    required super.description,
    required super.category,
    super.age = 'New',
    super.match = '',
    super.matchScore = 0,
    super.roles = const [],
    super.stack = const [],
    super.openRoles = const [],
    super.leader = 'Project Leader',
    super.leaderPhotoUrl,
    super.leaderRole = '',
    super.verified = false,
    super.members = 1,
    super.totalMembers = 1,
    super.commitment = '5–10h/w',
    super.stage = 'Building',
    super.isRemote = true,
    super.imageUrl,
    super.status = 'published',
    super.createdAt,
    super.recruitmentOpensAt,
    super.recruitmentDeadline,
    super.recruitmentStatus = 'open',
    super.weeklyHours,
    super.durationWeeks,
    super.terms = '',
    super.requireExitHandoff = true,
    super.acceptingApplications = true,
    super.hasExplicitSeatLimit = false,
    super.openSeatsCount,
    super.isCurrentUserMember = false,
    super.userApplicationId,
    super.userApplicationStatus,
    super.userApplicationRole,
    super.teamMembers = const [],
  });

  static DateTime? parseDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  static String formatAge(DateTime? createdAt, {DateTime? now}) {
    if (createdAt == null) return 'Active';
    final reference = now ?? DateTime.now();
    final diff = reference.difference(createdAt);
    if (diff.isNegative || diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    final weeks = (diff.inDays / 7).floor();
    if (weeks < 5) return '${weeks}w ago';
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${createdAt.day} ${months[createdAt.month - 1]}';
  }

  static String _formatTerm(String raw) {
    final normalized = raw.trim().toLowerCase();
    if (normalized == 'open_source') return 'Open source';
    if (normalized == 'learning') return 'Learning project';
    return raw.trim();
  }

  factory ExploreProjectModel.fromFirestore(
    String docId,
    Map<String, dynamic> data, {
    List<ExploreRoleEntity> extraRoles = const [],
    String? resolvedLeaderName,
    String? resolvedLeaderPhotoUrl,
    String? resolvedLeaderRole,
    bool? resolvedLeaderVerified,
    List<String> currentUserStack = const [],
    bool isCurrentUserMember = false,
    String? userApplicationId,
    String? userApplicationStatus,
    String? userApplicationRole,
    List<ExploreTeamMemberEntity> teamMembers = const [],
  }) {
    final rawCommitment = data['commitment'];
    final commitmentMap = rawCommitment is Map
        ? Map<String, dynamic>.from(rawCommitment)
        : <String, dynamic>{};

    final rawRules = data['rules'];
    final rulesMap = rawRules is Map
        ? Map<String, dynamic>.from(rawRules)
        : <String, dynamic>{};

    final weeklyHoursRaw =
        commitmentMap['weeklyHours'] ??
        commitmentMap['hoursPerWeek'] ??
        data['hoursPerWeek'];
    final durationWeeksRaw =
        commitmentMap['durationWeeks'] ??
        commitmentMap['duration'] ??
        data['duration'];

    final int? weeklyHours =
        (weeklyHoursRaw as num?)?.toInt() ??
        int.tryParse(weeklyHoursRaw?.toString() ?? '');
    final int? durationWeeks =
        (durationWeeksRaw as num?)?.toInt() ??
        int.tryParse(
          RegExp(r'\d+')
                  .firstMatch(durationWeeksRaw?.toString() ?? '')
                  ?.group(0) ??
              '',
        );

    String formattedCommitment;
    if (weeklyHoursRaw != null && weeklyHoursRaw.toString().trim().isNotEmpty) {
      final h = weeklyHoursRaw.toString().trim();
      final hoursLabel = h.endsWith('h') || h.endsWith('h/w') ? h : '${h}h/w';
      if (durationWeeksRaw != null &&
          durationWeeksRaw.toString().trim().isNotEmpty) {
        final d = durationWeeksRaw.toString().trim();
        final durationLabel = d.contains('w') ? d : '${d}w';
        formattedCommitment = '$hoursLabel · $durationLabel';
      } else {
        formattedCommitment = hoursLabel;
      }
    } else {
      formattedCommitment = 'Flexible';
    }

    final rawStack = data['techStack'];
    final List<String> parsedStack = rawStack is List
        ? rawStack
              .map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty)
              .toList()
        : const [];

    final parsedRoles = _parseRoles(
      data['roles'] ?? data['requiredRoles'] ?? commitmentMap['roles'],
      formattedCommitment,
    );
    final finalOpenRoles = extraRoles.isNotEmpty ? extraRoles : parsedRoles;

    final roleTitles = finalOpenRoles.isNotEmpty
        ? finalOpenRoles.map((r) => r.title).toList()
        : parsedStack.take(3).toList();

    final activeMembers = (data['activeMembers'] as num?)?.toInt() ?? 1;
    final hasExplicitSeatLimit =
        data['totalOpenSeats'] is num || finalOpenRoles.isNotEmpty;
    final rolesRemainingSum = finalOpenRoles.fold<int>(
      0,
      (total, r) => total + r.remainingSeats,
    );
    final openSeats =
        (data['totalOpenSeats'] as num?)?.toInt() ??
        (finalOpenRoles.isNotEmpty ? rolesRemainingSum : 0);
    final totalMembers = (activeMembers + openSeats) > activeMembers
        ? (activeMembers + openSeats)
        : activeMembers;

    final rawDomain = (data['domainId'] ?? data['domain'] ?? '')
        .toString()
        .trim();
    final domainLabel = ProjectImageResolver.displayDomainLabel(rawDomain);
    final ownerId = (data['createdByUserId'] ?? data['ownerId'] ?? '')
        .toString()
        .trim();

    final rawExplicitLeader = (data['leaderName'] ?? '').toString().trim();
    final leaderName =
        (resolvedLeaderName != null && resolvedLeaderName.trim().isNotEmpty)
        ? resolvedLeaderName.trim()
        : rawExplicitLeader.isNotEmpty
        ? rawExplicitLeader
        : 'Project Leader';

    final sanitizedImage = ProjectImageResolver.fromProjectFields(data);

    final createdAt = parseDate(data['createdAt'] ?? data['updatedAt']);
    final rawAccepting =
        data['acceptingApplications'] ??
        data['isAcceptingApplications'] ??
        rulesMap['acceptingApplications'];
    final acceptingApplications = rawAccepting is bool ? rawAccepting : true;

    final userStackLower = currentUserStack
        .map((s) => s.trim().toLowerCase())
        .where((s) => s.isNotEmpty)
        .toSet();
    final projectStackLower = parsedStack
        .map((s) => s.trim().toLowerCase())
        .where((s) => s.isNotEmpty)
        .toSet();
    var overlapCount = 0;
    if (userStackLower.isNotEmpty && projectStackLower.isNotEmpty) {
      overlapCount = projectStackLower
          .where((s) => userStackLower.contains(s))
          .length;
    }
    final matchPct = (userStackLower.isNotEmpty && projectStackLower.isNotEmpty)
        ? ((overlapCount / projectStackLower.length) * 100).round().clamp(
            0,
            100,
          )
        : 0;

    return ExploreProjectModel(
      id: docId,
      ownerId: ownerId,
      title: (data['projectName'] ?? data['title'] ?? 'Untitled Project')
          .toString()
          .trim(),
      description: (data['problemStatement'] ?? data['description'] ?? '')
          .toString()
          .trim(),
      category: domainLabel,
      age: formatAge(createdAt),
      match: matchPct > 0 ? '$matchPct% match' : '',
      matchScore: overlapCount,
      roles: roleTitles,
      stack: parsedStack,
      openRoles: finalOpenRoles.isNotEmpty
          ? finalOpenRoles
          : [
              ExploreRoleEntity(
                title: 'Contributor',
                commitment: formattedCommitment,
                filled: false,
              ),
            ],
      leader: leaderName,
      leaderPhotoUrl: ProjectImageResolver.sanitizeNetworkUrl(
        resolvedLeaderPhotoUrl,
      ),
      leaderRole: (resolvedLeaderRole ?? '').trim(),
      verified: resolvedLeaderVerified ?? (data['verified'] as bool?) ?? false,
      members: activeMembers,
      totalMembers: totalMembers,
      commitment: formattedCommitment,
      stage: (data['stage'] ?? 'Building').toString().trim(),
      isRemote: (data['isRemote'] as bool?) ?? true,
      imageUrl: sanitizedImage,
      status: (data['status'] ?? 'published').toString().trim(),
      createdAt: createdAt,
      recruitmentOpensAt: parseDate(data['recruitmentOpensAt']),
      recruitmentDeadline: parseDate(
        data['recruitmentDeadline'] ?? data['applicationDeadline'],
      ),
      recruitmentStatus: (data['recruitmentStatus'] ?? 'open')
          .toString()
          .trim(),
      weeklyHours: weeklyHours,
      durationWeeks: durationWeeks,
      terms: _formatTerm(
        (commitmentMap['term'] ?? rulesMap['terms'] ?? data['terms'] ?? '')
            .toString(),
      ),
      requireExitHandoff:
          (commitmentMap['requireExitHandoff'] ??
              rulesMap['requireExitHandoff'] ??
              data['requireExitHandoff'] ??
              true) ==
          true,
      acceptingApplications: acceptingApplications,
      hasExplicitSeatLimit: hasExplicitSeatLimit,
      openSeatsCount: openSeats,
      isCurrentUserMember: isCurrentUserMember,
      userApplicationId: userApplicationId,
      userApplicationStatus: userApplicationStatus,
      userApplicationRole: userApplicationRole,
      teamMembers: teamMembers,
    );
  }

  static List<ExploreRoleEntity> _parseRoles(
    dynamic raw,
    String fallbackCommitment,
  ) {
    if (raw == null) return const [];
    if (raw is Map) {
      return _parseRoles([
        for (final entry in raw.entries)
          if (entry.value is Map)
            {
              ...Map<String, dynamic>.from(entry.value as Map),
              'id': entry.key.toString(),
            },
      ], fallbackCommitment);
    }
    if (raw is List) {
      return raw
          .map((item) {
            if (item is Map) {
              final map = Map<String, dynamic>.from(item);
              final title =
                  (map['roleName'] ??
                          map['role'] ??
                          map['title'] ??
                          map['name'] ??
                          '')
                      .toString()
                      .trim();
              final totalSeats = (map['totalSeats'] as num?)?.toInt() ?? 1;
              final filledSeats = (map['filledSeats'] as num?)?.toInt() ?? 0;
              final explicitFilled = map['filled'] as bool?;
              final filled =
                  explicitFilled ??
                  (totalSeats > 0 && filledSeats >= totalSeats);
              final comm = (map['commitment'] ?? fallbackCommitment).toString();
              return ExploreRoleEntity(
                id: (map['id'] ?? map['roleId'])?.toString(),
                title: title,
                commitment: comm,
                filled: filled,
                subtitle: (map['subtitle'] ?? map['description'] ?? '')
                    .toString()
                    .trim(),
                totalSeats: totalSeats,
                filledSeats: filledSeats,
                skills: ExploreRoleEntity.parseSkills(map['skills']),
              );
            }
            return ExploreRoleEntity(
              title: item.toString().trim(),
              commitment: fallbackCommitment,
            );
          })
          .where((r) => r.title.isNotEmpty)
          .toList();
    }
    return const [];
  }
}
