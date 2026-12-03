import 'package:t2mna/features/create_team/domain/entities/team_role_entity.dart';
import 'package:t2mna/features/home/domain/entities/home_project_entity.dart';

class HomeProjectModel extends HomeProjectEntity {
  const HomeProjectModel({
    required super.id,
    required super.projectName,
    required super.problemStatement,
    required super.domainId,
    required super.techStack,
    super.roles = const [],
    required super.totalOpenSeats,
    required super.activeMembers,
    required super.hoursPerWeek,
    required super.duration,
    super.terms = 'Learning project',
    super.requireExitHandoff = true,
    required super.status,
  });

  static List<String> parseStringList(dynamic raw) {
    if (raw == null) return const [];
    if (raw is List) {
      return raw
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }
    if (raw is Map) {
      final result = <String>[];
      raw.forEach((key, value) {
        if (value is List) {
          result.addAll(
            value.map((e) => e.toString().trim()).where((e) => e.isNotEmpty),
          );
        } else if (value == true) {
          result.add(key.toString().trim());
        } else if (value != null && value.toString().trim().isNotEmpty) {
          result.add(value.toString().trim());
        }
      });
      return result;
    }
    return const [];
  }

  static List<TeamRoleEntity> parseRoles(dynamic rawRoles) {
    if (rawRoles == null) return const [];
    if (rawRoles is List) {
      return rawRoles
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
              final count =
                  ((map['count'] ??
                              map['seats'] ??
                              map['openSeats'] ??
                              map['neededCount'] ??
                              0)
                          as num?)
                      ?.toInt() ??
                  0;
              return TeamRoleEntity(
                title: title,
                subtitle: (map['subtitle'] ?? '').toString(),
                category: (map['category'] ?? '').toString(),
                count: count,
              );
            }
            return TeamRoleEntity(
              title: item.toString().trim(),
              subtitle: '',
              category: '',
              count: 1,
            );
          })
          .where((r) => r.title.isNotEmpty)
          .toList();
    }
    if (rawRoles is Map) {
      return rawRoles.entries
          .map(
            (e) => TeamRoleEntity(
              title: e.key.toString().trim(),
              subtitle: '',
              category: '',
              count: (e.value as num?)?.toInt() ?? 0,
            ),
          )
          .where((r) => r.title.isNotEmpty)
          .toList();
    }
    return const [];
  }

  factory HomeProjectModel.fromFirestore(
    String docId,
    Map<String, dynamic> data, {
    List<TeamRoleEntity> extraRoles = const [],
  }) {
    final rawCommitment = data['commitment'];
    final commitment = rawCommitment is Map
        ? Map<String, dynamic>.from(rawCommitment)
        : <String, dynamic>{};

    final weeklyHours =
        commitment['weeklyHours'] ??
        commitment['hoursPerWeek'] ??
        data['hoursPerWeek'];
    final durationWeeks =
        commitment['durationWeeks'] ??
        commitment['duration'] ??
        data['duration'];

    final rawRules = data['rules'];
    final rules = rawRules is Map
        ? Map<String, dynamic>.from(rawRules)
        : <String, dynamic>{};

    final parsedRoles = parseRoles(
      data['roles'] ?? data['requiredRoles'] ?? commitment['roles'],
    );
    final List<TeamRoleEntity> finalRoles = List<TeamRoleEntity>.from(
      parsedRoles.isNotEmpty ? parsedRoles : extraRoles,
    );

    final rolesSeatsSum = finalRoles.fold<int>(0, (sum, r) => sum + r.count);
    final openSeats =
        (data['totalOpenSeats'] as num?)?.toInt() ?? rolesSeatsSum;

    String formattedHours;
    if (weeklyHours is num) {
      formattedHours = '${weeklyHours}h/w';
    } else if (weeklyHours != null &&
        weeklyHours.toString().trim().isNotEmpty) {
      final rawStr = weeklyHours.toString().trim();
      formattedHours = rawStr.endsWith('h/w') || rawStr.endsWith('h')
          ? rawStr
          : '${rawStr}h/w';
    } else {
      formattedHours = 'Not specified';
    }

    String formattedDuration;
    if (durationWeeks is num) {
      formattedDuration = '$durationWeeks weeks';
    } else if (durationWeeks != null &&
        durationWeeks.toString().trim().isNotEmpty) {
      formattedDuration = durationWeeks.toString().trim();
    } else {
      formattedDuration = 'Not specified';
    }

    return HomeProjectModel(
      id: docId,
      projectName: (data['projectName'] ?? 'Untitled Project').toString(),
      problemStatement: (data['problemStatement'] ?? '').toString(),
      domainId: (data['domainId'] ?? '').toString(),
      techStack: parseStringList(data['techStack']),
      roles: finalRoles,
      totalOpenSeats: openSeats,
      activeMembers: (data['activeMembers'] as num?)?.toInt() ?? 1,
      hoursPerWeek: formattedHours,
      duration: formattedDuration,
      terms: (rules['terms'] ?? data['terms'] ?? 'Learning project').toString(),
      requireExitHandoff:
          (rules['requireExitHandoff'] ?? data['requireExitHandoff'] ?? true) ==
          true,
      status: (data['status'] ?? 'published').toString(),
    );
  }
}
