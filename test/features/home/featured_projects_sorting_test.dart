import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/features/home/domain/entities/home_project_entity.dart';
import 'package:t2mna/features/home/domain/entities/home_summary_entity.dart';

void main() {
  test('HomeSummaryEntity.selectFeaturedProjects sorts by createdAt descending and limits to 4', () {
    final now = DateTime(2026, 12, 22);
    HomeProjectEntity makeProject(
      String id,
      DateTime createdAt, {
      String status = 'published',
    }) {
      return HomeProjectEntity(
        id: id,
        ownerId: 'owner_$id',
        projectName: 'Project $id',
        problemStatement: 'Problem $id',
        domainId: 'mobile',
        techStack: const ['Flutter'],
        totalOpenSeats: 2,
        activeMembers: 1,
        hoursPerWeek: '10h/w',
        duration: '4 weeks',
        status: status,
        createdAt: createdAt,
      );
    }

    final projects = [
      makeProject('1', now.subtract(const Duration(days: 5))),
      makeProject('2', now.subtract(const Duration(days: 1))),
      makeProject('3', now),
      makeProject('4', now.subtract(const Duration(days: 2))),
      makeProject('5', now.subtract(const Duration(days: 3))),
      makeProject('draft', now.add(const Duration(days: 1)), status: 'draft'),
    ];

    final selected = HomeSummaryEntity.selectFeaturedProjects(
      publishedProjects: projects,
      currentUserId: 'me',
      memberProjectIds: const {},
      appliedProjectIds: const {},
      userStack: const ['Flutter'],
    );

    expect(selected.map((p) => p.id).toList(), ['3', '2', '4', '5']);
  });

  test('active projects remain eligible for the Home recommendations', () {
    final active = HomeProjectEntity(
      id: 'active',
      ownerId: 'owner_active',
      projectName: 'Active project',
      problemStatement: 'An active project',
      domainId: 'mobile',
      techStack: const ['Flutter'],
      totalOpenSeats: 1,
      activeMembers: 1,
      hoursPerWeek: '8h/w',
      duration: '4 weeks',
      status: 'active',
      createdAt: DateTime(2026, 12, 22),
    );

    final selected = HomeSummaryEntity.selectFeaturedProjects(
      publishedProjects: [active],
      currentUserId: 'me',
      memberProjectIds: const {},
      appliedProjectIds: const {},
      userStack: const ['Flutter'],
    );

    expect(selected.map((project) => project.id), ['active']);
  });
}
