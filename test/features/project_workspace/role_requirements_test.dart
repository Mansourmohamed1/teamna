import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/features/create_team/domain/entities/tech_catalog_entity.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';

void main() {
  test('role requirements preserve skill priorities and seat information', () {
    final role = ProjectRequiredRoleModel.fromMap({
      'title': 'Engineer',
      'subtitle': 'Mobile',
      'category': 'mobile',
      'totalSeats': 3,
      'filledSeats': 1,
      'skills': [
        {'id': 'dart', 'name': 'Dart', 'priority': 'mustHave'},
        {'name': 'Kotlin', 'priority': 'niceToHave', 'isCustom': true},
      ],
    });
    final restored = ProjectRequiredRoleModel.fromMap(role.toMap());
    expect(restored.openSeats, 2);
    expect(restored.skills.map((s) => s.priority), [
      SkillPriority.mustHave,
      SkillPriority.niceToHave,
    ]);
    expect(restored.skills.first.id, 'dart');
  });

  test('legacy roles without skills remain editable', () {
    final role = ProjectRequiredRoleModel.fromMap({
      'title': 'Designer',
      'totalSeats': 1,
      'filledSeats': 0,
    });
    expect(role.skills, isEmpty);
  });
}
