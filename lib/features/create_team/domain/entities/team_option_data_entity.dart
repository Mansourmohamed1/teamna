import 'package:t2mna/features/create_team/domain/entities/tech_catalog_entity.dart';
import 'package:t2mna/features/create_team/domain/entities/team_role_entity.dart';

class TeamOptionsDataEntity {
  final List<String> domains;
  final Map<String, List<String>> techCategories;
  final List<TeamRoleEntity> availableRoles;
  final TechCatalogData techCatalog;

  const TeamOptionsDataEntity({
    required this.domains,
    required this.techCategories,
    required this.availableRoles,
    this.techCatalog = const TechCatalogData(),
  });
}
