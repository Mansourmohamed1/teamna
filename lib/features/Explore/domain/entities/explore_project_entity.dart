class ExploreRoleEntity {
  final String title;
  final String commitment;
  final bool filled;

  const ExploreRoleEntity({
    required this.title,
    required this.commitment,
    this.filled = false,
  });
}

class ExploreProjectEntity {
  final String id;
  final String title;
  final String description;
  final String category;
  final String age;
  final String match;
  final List<String> roles;
  final List<String> stack;
  final List<ExploreRoleEntity> openRoles;
  final String leader;
  final bool verified;
  final int members;
  final int totalMembers;
  final String commitment;
  final String stage;
  final bool isRemote;

  const ExploreProjectEntity({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    this.age = 'New',
    this.match = '90% match',
    this.roles = const [],
    this.stack = const [],
    this.openRoles = const [],
    this.leader = 'Team Leader',
    this.verified = false,
    this.members = 1,
    this.totalMembers = 1,
    this.commitment = '5–10h/w',
    this.stage = 'Building',
    this.isRemote = true,
  });
}
