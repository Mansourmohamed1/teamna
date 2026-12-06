import 'package:t2mna/features/Explore/domain/entities/explore_project_entity.dart';

class ExploreProjectModel extends ExploreProjectEntity {
  const ExploreProjectModel({
    required super.id,
    required super.title,
    required super.description,
    required super.category,
    super.age = 'New',
    super.match = '90% match',
    super.roles = const [],
    super.stack = const [],
    super.openRoles = const [],
    super.leader = 'Team Leader',
    super.verified = false,
    super.members = 1,
    super.totalMembers = 1,
    super.commitment = '5–10h/w',
    super.stage = 'Building',
    super.isRemote = true,
  });

  factory ExploreProjectModel.fromFirestore(
    String docId,
    Map<String, dynamic> data, {
    List<ExploreRoleEntity> extraRoles = const [],
    String? resolvedLeaderName,
  }) {
    final rawCommitment = data['commitment'];
    final commitmentMap = rawCommitment is Map
        ? Map<String, dynamic>.from(rawCommitment)
        : <String, dynamic>{};

    final weeklyHours =
        commitmentMap['weeklyHours'] ??
        commitmentMap['hoursPerWeek'] ??
        data['hoursPerWeek'];
    final durationWeeks =
        commitmentMap['durationWeeks'] ??
        commitmentMap['duration'] ??
        data['duration'];

    String formattedCommitment;
    if (weeklyHours != null && weeklyHours.toString().trim().isNotEmpty) {
      final h = weeklyHours.toString().trim();
      final hoursLabel = h.endsWith('h') || h.endsWith('h/w') ? h : '${h}h/w';
      if (durationWeeks != null && durationWeeks.toString().trim().isNotEmpty) {
        formattedCommitment = '$hoursLabel · ${durationWeeks}w';
      } else {
        formattedCommitment = hoursLabel;
      }
    } else {
      formattedCommitment = '5–10h/w';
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
    final finalOpenRoles = parsedRoles.isNotEmpty ? parsedRoles : extraRoles;

    final roleTitles = finalOpenRoles.isNotEmpty
        ? finalOpenRoles.map((r) => r.title).toList()
        : parsedStack.take(3).toList();

    final activeMembers = (data['activeMembers'] as num?)?.toInt() ?? 1;
    final openSeats =
        (data['totalOpenSeats'] as num?)?.toInt() ??
        finalOpenRoles.where((r) => !r.filled).length;
    final totalMembers = (activeMembers + openSeats) > activeMembers
        ? (activeMembers + openSeats)
        : activeMembers;

    final domain = (data['domainId'] ?? data['domain'] ?? 'General')
        .toString()
        .trim();
    final leaderName =
        (resolvedLeaderName != null && resolvedLeaderName.trim().isNotEmpty)
        ? resolvedLeaderName.trim()
        : (data['leaderName'] ?? data['createdByUserId'] ?? 'Team Leader')
              .toString()
              .trim();

    return ExploreProjectModel(
      id: docId,
      title: (data['projectName'] ?? data['title'] ?? 'Untitled Project')
          .toString(),
      description: (data['problemStatement'] ?? data['description'] ?? '')
          .toString(),
      category: domain.isEmpty ? 'General' : domain,
      age: 'New',
      match: '88% match',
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
      leader: leaderName.isEmpty ? 'Team Leader' : leaderName,
      verified: (data['verified'] as bool?) ?? false,
      members: activeMembers,
      totalMembers: totalMembers,
      commitment: formattedCommitment,
      stage: (data['stage'] ?? 'Building').toString(),
      isRemote: (data['isRemote'] as bool?) ?? true,
    );
  }

  static List<ExploreRoleEntity> _parseRoles(
    dynamic raw,
    String fallbackCommitment,
  ) {
    if (raw == null) return const [];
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
              final filled = (map['filled'] as bool?) ?? false;
              final comm = (map['commitment'] ?? fallbackCommitment).toString();
              return ExploreRoleEntity(
                title: title,
                commitment: comm,
                filled: filled,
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
