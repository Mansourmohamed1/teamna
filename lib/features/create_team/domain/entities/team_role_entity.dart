class TeamRoleEntity {
  final String title;
  final String subtitle;
  final String
  category; // 'mobile', 'backend', 'design', 'qa' لتحديد الأيقونة في الـ UI
  final int count;

  const TeamRoleEntity({
    required this.title,
    required this.subtitle,
    required this.category,
    this.count = 0,
  });

  TeamRoleEntity copyWith({
    String? title,
    String? subtitle,
    String? category,
    int? count,
  }) {
    return TeamRoleEntity(
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      category: category ?? this.category,
      count: count ?? this.count,
    );
  }
}
