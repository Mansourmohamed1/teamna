import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/core/shared/recruitment_window.dart';
import 'package:t2mna/features/Explore/domain/entities/explore_project_entity.dart';
import 'package:t2mna/features/create_team/domain/entities/tech_catalog_entity.dart';
import 'package:t2mna/features/create_team/data/models/project_model.dart';
import 'package:t2mna/features/home/data/models/home_project_model.dart';
import 'package:t2mna/features/project_workspace/domain/project_lifecycle.dart';

void main() {
  test(
    'role requirements retain their priorities and ignore empty entries',
    () {
      final skills = ExploreRoleEntity.parseSkills([
        {'name': 'Dart', 'priority': 'mustHave'},
        {'name': 'Firebase', 'priority': 'niceToHave'},
        null,
        {'name': ''},
      ]);
      expect(skills.map((skill) => skill.name), ['Dart', 'Firebase']);
      expect(skills.last.priority, SkillPriority.niceToHave);
      expect(ExploreRoleEntity.parseSkills(null), isEmpty);
    },
  );

  test('workspace lifecycle is independent of recruitment', () {
    expect(workspaceProjectTab('published'), WorkspaceProjectTab.active);
    expect(workspaceProjectTab('completed'), WorkspaceProjectTab.completed);
    expect(workspaceProjectTab('archived'), WorkspaceProjectTab.archived);
    expect(workspaceProjectTab('draft'), isNull);
  });

  test('application window includes opening and excludes closing', () {
    final start = DateTime.utc(2030, 1, 1);
    final end = start.add(const Duration(days: 7));
    final window = RecruitmentWindow(opensAt: start, closesAt: end);
    expect(window.isValid, isTrue);
    expect(
      window.stateAt(start.subtract(const Duration(seconds: 1))),
      RecruitmentWindowState.scheduled,
    );
    expect(window.stateAt(start), RecruitmentWindowState.open);
    expect(window.stateAt(end), RecruitmentWindowState.expired);
    expect(window.stateAt(start, closed: true), RecruitmentWindowState.closed);
    expect(RecruitmentWindow(opensAt: start, closesAt: start).isValid, isFalse);
    expect(const RecruitmentWindow().isValid, isFalse);
  });

  test('future and expired projects are excluded from featured results', () {
    final now = DateTime.now().toUtc();
    HomeProjectModel project(Map<String, dynamic> dates) =>
        HomeProjectModel.fromFirestore('p', {'status': 'published', ...dates});
    expect(
      project({'recruitmentOpensAt': now.add(const Duration(days: 1))})
          .isEligibleForRecommendation,
      isFalse,
    );
    expect(
      project({'recruitmentDeadline': now.subtract(const Duration(days: 1))})
          .isEligibleForRecommendation,
      isFalse,
    );
    expect(project({}).isEligibleForRecommendation, isTrue);
    expect(
      project({'recruitmentStatus': 'closed'}).isEligibleForRecommendation,
      isFalse,
    );
  });

  test('project creation serializes the schedule as UTC timestamps', () {
    final start = DateTime.utc(2030, 1, 1);
    final end = start.add(const Duration(days: 7));
    final model = ProjectModel(
      ownerId: 'u',
      projectName: 'Project',
      problemStatement: '',
      domain: 'mobile',
      techStack: const [],
      structuredTechnologies: const [],
      roles: const [],
      hoursPerWeek: '5–10h',
      duration: '8 weeks',
      terms: 'Learning project',
      requireExitHandoff: true,
      status: 'published',
      recruitmentOpensAt: start,
      recruitmentDeadline: end,
    );
    final data = model.toFirestore(docId: 'p', url: 'https://example.org/p/p');
    expect(data['recruitmentOpensAt'].toDate().toUtc(), start);
    expect(data['recruitmentDeadline'].toDate().toUtc(), end);
  });
}
