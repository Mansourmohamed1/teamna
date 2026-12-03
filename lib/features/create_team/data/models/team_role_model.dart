import 'package:t2mna/features/create_team/domain/entities/team_role_entity.dart';

class TeamRoleModel extends TeamRoleEntity {
  const TeamRoleModel({
    required super.title,
    required super.subtitle,
    required super.category,
    super.count = 0,
  });

  factory TeamRoleModel.fromMap(Map<String, dynamic> map) {
    return TeamRoleModel(
      title: map['title'] ?? '',
      subtitle: map['subtitle'] ?? '',
      category: map['category'] ?? 'mobile',
      count: map['totalSeats'] ?? map['count'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'subtitle': subtitle,
      'category': category,
      'totalSeats': count,
      'filledSeats': 0,
    };
  }

  factory TeamRoleModel.fromEntity(TeamRoleEntity entity) {
    return TeamRoleModel(
      title: entity.title,
      subtitle: entity.subtitle,
      category: entity.category,
      count: entity.count,
    );
  }
}
