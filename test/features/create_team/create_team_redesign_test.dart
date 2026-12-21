import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/features/create_team/data/models/project_model.dart';
import 'package:t2mna/features/create_team/data/models/team_role_model.dart';
import 'package:t2mna/features/create_team/domain/entities/master_track_catalog.dart';
import 'package:t2mna/features/create_team/domain/entities/project_entity.dart';
import 'package:t2mna/features/create_team/domain/entities/role_suggestion_engine.dart';
import 'package:t2mna/features/create_team/domain/entities/tech_catalog_entity.dart';
import 'package:t2mna/features/create_team/domain/entities/team_option_data_entity.dart';
import 'package:t2mna/features/create_team/domain/repositories/create_team_repository.dart';
import 'package:t2mna/features/create_team/domain/usecases/get_team_options_usecase.dart';
import 'package:t2mna/features/create_team/domain/usecases/save_project_usecase.dart';
import 'package:t2mna/features/create_team/presentation/cubit/create_team_cubit.dart';

class _FakeCreateTeamRepo implements CreateTeamRepositoryInterface {
  @override
  Future<TeamOptionsDataEntity> getTeamOptions() async {
    return const TeamOptionsDataEntity(
      domains: ['EdTech', 'FinTech'],
      techCategories: {
        'Mobile': ['Flutter', 'Kotlin'],
        'Front-End': ['React', 'Next.js'],
      },
      availableRoles: [],
      techCatalog: TechCatalogData(
        tracks: [
          TrackCatalogItem(
            id: 'mobile',
            name: 'Mobile Development',
            specializations: [
              SpecializationCatalogItem(
                id: 'flutter',
                trackId: 'mobile',
                name: 'Flutter',
                suggestedTechIds: ['flutter', 'dart'],
                suggestedRoles: [
                  SuggestedRoleTemplate(
                    title: 'Flutter Developer',
                    subtitle: 'Mobile · Flutter',
                    category: 'mobile',
                  ),
                ],
              ),
              SpecializationCatalogItem(
                id: 'android_native',
                trackId: 'mobile',
                name: 'Android Native',
                suggestedTechIds: ['kotlin'],
                suggestedRoles: [
                  SuggestedRoleTemplate(
                    title: 'Android Developer',
                    subtitle: 'Mobile · Kotlin',
                    category: 'mobile',
                  ),
                ],
              ),
            ],
          ),
          TrackCatalogItem(
            id: 'frontend',
            name: 'Front-End Development',
            specializations: [
              SpecializationCatalogItem(
                id: 'react',
                trackId: 'frontend',
                name: 'React',
                suggestedTechIds: ['react'],
                suggestedRoles: [
                  SuggestedRoleTemplate(
                    title: 'Front-End Developer',
                    subtitle: 'Web · React',
                    category: 'frontend',
                  ),
                ],
              ),
              SpecializationCatalogItem(
                id: 'nextjs',
                trackId: 'frontend',
                name: 'Next.js',
                suggestedTechIds: ['nextjs'],
                suggestedRoles: [
                  SuggestedRoleTemplate(
                    title: 'Front-End Developer',
                    subtitle: 'Web · Next.js',
                    category: 'frontend',
                  ),
                ],
              ),
            ],
          ),
        ],
        technologies: [
          TechCatalogItem(
            id: 'flutter',
            name: 'Flutter',
            normalizedName: 'flutter',
          ),
          TechCatalogItem(id: 'dart', name: 'Dart', normalizedName: 'dart'),
          TechCatalogItem(
            id: 'kotlin',
            name: 'Kotlin',
            normalizedName: 'kotlin',
          ),
          TechCatalogItem(id: 'react', name: 'React', normalizedName: 'react'),
          TechCatalogItem(
            id: 'nextjs',
            name: 'Next.js',
            normalizedName: 'next.js',
          ),
        ],
      ),
    );
  }

  @override
  Future<ProjectEntity> saveProject(
    ProjectEntity project, {
    String? localCoverImagePath,
    bool removeCoverImage = false,
    void Function(double progress)? onUploadProgress,
  }) async => project;
}

void main() {
  late CreateTeamCubit cubit;

  setUp(() async {
    final repo = _FakeCreateTeamRepo();
    cubit = CreateTeamCubit(
      getTeamOptionsUseCase: GetTeamOptionsUseCase(repo),
      saveProjectUseCase: SaveProjectUseCase(repo),
    );
    await cubit.loadInitialOptions();
  });

  tearDown(() => cubit.close());

  test('new project starts with no track, specialization, tech, or role', () {
    expect(cubit.formData.selectedTrackIds, isEmpty);
    expect(cubit.formData.selectedSpecializationIds, isEmpty);
    expect(cubit.formData.selectedStacks, isEmpty);
    expect(cubit.formData.roles, isEmpty);
  });

  test('role generation, quantity preservation, and multi-source merging', () {
    final tracks = cubit.formData.techCatalog.tracks;
    final flutter = tracks[0].specializations[0];
    final android = tracks[0].specializations[1];
    final react = tracks[1].specializations[0];
    final nextjs = tracks[1].specializations[1];

    cubit.toggleSpecialization(flutter);
    expect(cubit.formData.roles.length, 1);
    expect(cubit.formData.roles.first.title, 'Flutter Developer');
    expect(cubit.formData.roles.first.count, 1);

    // Adjust quantity to 3 and add another specialization
    cubit.incrementRole(0);
    cubit.incrementRole(0);
    expect(cubit.formData.roles.first.count, 3);

    cubit.toggleSpecialization(android);
    expect(cubit.formData.roles.length, 2);
    expect(cubit.formData.roles.first.count, 3);

    // Merge React + Next.js into single Front-End Developer role with 2 sources
    cubit.toggleSpecialization(react);
    cubit.toggleSpecialization(nextjs);
    final feRoles = cubit.formData.roles
        .where((r) => r.title == 'Front-End Developer')
        .toList();
    expect(feRoles.length, 1);
    expect(
      feRoles.first.sourceSpecializationIds,
      containsAll(['react', 'nextjs']),
    );

    // Removing React keeps Front-End Developer because Next.js is still active
    cubit.toggleSpecialization(react);
    expect(
      cubit.formData.roles.any((r) => r.title == 'Front-End Developer'),
      isTrue,
    );

    // Removing Next.js removes Front-End Developer
    cubit.toggleSpecialization(nextjs);
    expect(
      cubit.formData.roles.any((r) => r.title == 'Front-End Developer'),
      isFalse,
    );
  });

  test(
    'dismissed generated role does not reappear on subsequent Step 2 changes',
    () {
      final tracks = cubit.formData.techCatalog.tracks;
      final flutter = tracks[0].specializations[0];
      final android = tracks[0].specializations[1];

      cubit.toggleSpecialization(flutter);
      expect(cubit.formData.roles.length, 1);

      // Manually delete Flutter Developer
      cubit.removeRole(0);
      expect(cubit.formData.roles, isEmpty);

      // Adding Android Native must NOT resurrect Flutter Developer
      cubit.toggleSpecialization(android);
      expect(cubit.formData.roles.length, 1);
      expect(cubit.formData.roles.first.title, 'Android Developer');
    },
  );

  test(
    'custom roles survive specialization changes and duplicates are blocked',
    () {
      final tracks = cubit.formData.techCatalog.tracks;
      final flutter = tracks[0].specializations[0];

      expect(cubit.addCustomRole('DevRel'), isNull);
      expect(cubit.addCustomRole('  devrel '), isNotNull);

      cubit.toggleSpecialization(flutter);
      cubit.clearSpecializations();
      expect(cubit.formData.roles.length, 1);
      expect(cubit.formData.roles.first.title, 'DevRel');
    },
  );

  test(
    'model serialization and draft restoration preserve new & legacy fields',
    () {
      final role = TeamRoleModel.fromMap({
        'title': 'Flutter Developer',
        'subtitle': 'Mobile',
        'category': 'mobile',
        'totalSeats': 2,
        'sourceSpecializationIds': ['flutter'],
      });
      expect(role.toMap()['sourceSpecializationIds'], ['flutter']);

      const project = ProjectModel(
        id: 'p1',
        ownerId: 'u1',
        projectName: 'T2MNA',
        problemStatement: 'Build teams',
        domain: 'EdTech',
        mainTrackId: 'mobile',
        mainTrackName: 'Mobile Development',
        selectedTrackIds: ['mobile'],
        selectedSpecializationIds: ['flutter'],
        techStack: ['Flutter'],
        structuredTechnologies: [
          ProjectTechnologyEntry(
            id: 'flutter',
            name: 'Flutter',
            isCustom: false,
          ),
        ],
        roles: [],
        hoursPerWeek: '5–10h',
        duration: '8 weeks',
        terms: 'Learning project',
        requireExitHandoff: true,
        status: 'draft',
      );
      final map = project.toFirestore(docId: 'p1', url: 't2mna.app/p/t2mna-p1');
      expect(map['selectedTrackIds'], ['mobile']);
      expect(map['selectedSpecializationIds'], ['flutter']);
      expect(map['techStack'], ['Flutter']);

      cubit.loadDraft(project);
      expect(cubit.formData.selectedTrackIds, {'mobile'});
      expect(cubit.formData.selectedSpecializationIds, {'flutter'});
      expect(cubit.formData.selectedStacks, {'Flutter'});
    },
  );

  test('MasterTrackCatalog has 18 tracks, 8 categories covering all 18 tracks, and Full Stack is optional', () {
    expect(MasterTrackCatalog.tracks.length, 18);
    expect(MasterTrackCatalog.categories.length, 8);
    final mappedIds = MasterTrackCatalog.categories
        .expand((c) => c.trackIds)
        .toList();
    final catalogIds = MasterTrackCatalog.tracks.map((t) => t.id).toSet();
    expect(mappedIds.toSet(), catalogIds);
    expect(mappedIds.length, 18);

    // Selecting Frontend + Backend offers Full Stack as an optional suggestion only
    final result = RoleSuggestionEngine.reconcile(
      catalog: MasterTrackCatalog.catalog,
      selectedSpecIds: {'frontend_web', 'backend_dev'},
      currentRoles: const [],
      dismissedRoleKeys: const {},
    );
    expect(
      result.activeRoles.any((r) => r.templateId == 'role_frontend_dev'),
      isTrue,
    );
    expect(
      result.activeRoles.any((r) => r.templateId == 'role_backend_dev'),
      isTrue,
    );
    expect(
      result.activeRoles.any((r) => r.templateId == 'role_fullstack_dev'),
      isFalse,
    );
    expect(
      result.dismissedSuggestions.any(
        (r) => r.templateId == 'role_fullstack_dev',
      ),
      isTrue,
    );

    final techIds = MasterTrackCatalog.technologies.map((t) => t.id).toSet();
    expect(
      techIds,
      containsAll([
        'flutter',
        'react_native',
        'react',
        'angular',
        'vue',
        'nextjs',
        'svelte',
        'nodejs',
        'dotnet',
        'laravel',
        'spring_boot',
        'go',
      ]),
    );
  });

  test(
    'custom track creation, editable skills, and restore dismissed suggestion',
    () {
      // Custom track creation
      expect(cubit.addCustomTrack(name: '   '), isNotNull);
      expect(
        cubit.addCustomTrack(
          name: 'Robotics & Drones',
          description: 'Autonomous flight systems',
          specializations: ['Flight Control'],
          skills: ['ROS2', 'C++'],
        ),
        isNull,
      );
      expect(cubit.addCustomTrack(name: 'robotics & drones'), isNotNull);
      expect(cubit.formData.customTracks.length, 1);
      expect(cubit.formData.roles.length, 1);
      expect(cubit.formData.roles.first.title, 'Flight Control Specialist');

      // Editable skills & role title
      cubit.updateRoleDetails(
        index: 0,
        title: 'Drone Flight Engineer',
        skills: const [
          ProjectSkillRequirement(
            name: 'ROS2',
            priority: SkillPriority.mustHave,
          ),
          ProjectSkillRequirement(
            name: 'Gazebo',
            priority: SkillPriority.niceToHave,
            isCustom: true,
          ),
        ],
      );
      expect(cubit.formData.roles.first.title, 'Drone Flight Engineer');
      expect(cubit.formData.roles.first.mustHaveCount, 1);
      expect(cubit.formData.roles.first.niceToHaveCount, 1);
      expect(cubit.formData.roles.first.sourceLabel, 'Customized');

      // Dismiss & restore generated role
      final tracks = cubit.formData.techCatalog.tracks;
      final flutter = tracks[0].specializations[0];
      cubit.toggleSpecialization(flutter);
      final flutterIdx = cubit.formData.roles.indexWhere(
        (r) => r.title == 'Flutter Developer',
      );
      expect(flutterIdx, isNot(-1));
      final removedRole = cubit.formData.roles[flutterIdx];
      cubit.removeRole(flutterIdx);
      expect(
        cubit.formData.availableSuggestions.any(
          (r) => r.title == 'Flutter Developer',
        ),
        isTrue,
      );

      cubit.restoreSuggestedRole(removedRole);
      expect(
        cubit.formData.roles.any((r) => r.title == 'Flutter Developer'),
        isTrue,
      );
      expect(
        cubit.formData.availableSuggestions.any(
          (r) => r.title == 'Flutter Developer',
        ),
        isFalse,
      );
    },
  );

  test('all 8 category image assets exist on disk', () {
    expect(MasterTrackCatalog.categories.length, 8);
    for (final cat in MasterTrackCatalog.categories) {
      expect(
        cat.imageAsset.startsWith('assets/images/categories/'),
        isTrue,
        reason: 'Category ${cat.id} should use dedicated category asset',
      );
      expect(
        File(cat.imageAsset).existsSync(),
        isTrue,
        reason: 'Missing asset file on disk: ${cat.imageAsset}',
      );
    }
  });

  test(
    'full Step 2 -> Step 3 -> Step 2 -> Save & Draft Restore flow maintains data integrity',
    () async {
      final masterRepo = _MasterCatalogRepo();
      final flowCubit = CreateTeamCubit(
        getTeamOptionsUseCase: GetTeamOptionsUseCase(masterRepo),
        saveProjectUseCase: SaveProjectUseCase(masterRepo),
      );
      await flowCubit.loadInitialOptions();

      final catalog = flowCubit.formData.techCatalog;
      final flutterSpec = catalog.findSpecialization('flutter')!;
      final frontendSpec = catalog.findSpecialization('frontend_web')!;
      final backendSpec = catalog.findSpecialization('backend_dev')!;
      final qaSpec = catalog.findSpecialization('manual_qa')!;

      // Select Flutter, Frontend (React + TypeScript), Backend (Node.js)
      flowCubit.toggleSpecialization(flutterSpec);
      flowCubit.toggleSpecialization(frontendSpec);
      flowCubit.toggleStack('React');
      flowCubit.toggleStack('TypeScript');
      flowCubit.toggleSpecialization(backendSpec);
      flowCubit.toggleStack('Node.js');

      // Full Stack must NOT be auto-activated
      expect(
        flowCubit.formData.selectedSpecializationIds,
        isNot(contains('fullstack_web')),
      );
      expect(
        flowCubit.formData.roles.any((r) => r.templateId == 'role_fullstack_dev'),
        isFalse,
      );
      expect(
        flowCubit.formData.availableSuggestions.any(
          (r) => r.templateId == 'role_fullstack_dev',
        ),
        isTrue,
      );

      // Adjust quantity on Flutter Developer
      final flutterIdx = flowCubit.formData.roles.indexWhere(
        (r) => r.templateId == 'role_flutter_dev',
      );
      expect(flutterIdx, isNot(-1));
      flowCubit.incrementRole(flutterIdx);
      expect(flowCubit.formData.roles[flutterIdx].count, 2);

      // Remove Node.js Developer
      final nodejsIdx = flowCubit.formData.roles.indexWhere(
        (r) => r.templateId == 'role_nodejs_dev',
      );
      expect(nodejsIdx, isNot(-1));
      final removedNodejs = flowCubit.formData.roles[nodejsIdx];
      flowCubit.removeRole(nodejsIdx);

      // Navigate back to Step 2 and add QA specialization
      flowCubit.toggleSpecialization(qaSpec);

      // Removed Node.js role must NOT reappear, and Flutter count stays 2
      expect(
        flowCubit.formData.roles.any((r) => r.templateId == 'role_nodejs_dev'),
        isFalse,
      );
      final updatedFlutter = flowCubit.formData.roles.firstWhere(
        (r) => r.templateId == 'role_flutter_dev',
      );
      expect(updatedFlutter.count, 2);

      // Restore dismissed Node.js role without duplicates
      flowCubit.restoreSuggestedRole(removedNodejs);
      expect(
        flowCubit.formData.roles
            .where((r) => r.templateId == 'role_nodejs_dev')
            .length,
        1,
      );

      // Draft serialization preserves everything
      flowCubit.updateProblemInfo(
        projectName: 'Flow Test App',
        problemStatement: 'End to end flow verification',
      );
      final saved = ProjectModel(
        id: 'proj_flow',
        ownerId: 'user_1',
        projectName: flowCubit.formData.projectName,
        problemStatement: flowCubit.formData.problemStatement,
        domain: flowCubit.formData.selectedDomain,
        selectedTrackIds: flowCubit.formData.selectedTrackIds.toList(),
        selectedSpecializationIds:
            flowCubit.formData.selectedSpecializationIds.toList(),
        dismissedRoleKeys: flowCubit.formData.dismissedGeneratedRoleKeys.toList(),
        techStack: flowCubit.formData.selectedStacks.toList(),
        roles: flowCubit.formData.roles,
        hoursPerWeek: flowCubit.formData.selectedHours,
        duration: flowCubit.formData.selectedDuration,
        terms: flowCubit.formData.selectedTerm,
        requireExitHandoff: flowCubit.formData.requireExitHandoff,
        status: 'draft',
      );
      final firestoreMap = saved.toFirestore(
        docId: 'proj_flow',
        url: 'https://t2mna.app/projects/proj_flow',
      );
      expect(
        firestoreMap['techStack'],
        containsAll(['React', 'TypeScript', 'Node.js']),
      );
      expect(
        firestoreMap['selectedSpecializationIds'],
        containsAll(['flutter', 'frontend_web', 'backend_dev', 'manual_qa']),
      );
      expect(firestoreMap['dismissedRoleKeys'], isNull);
      await flowCubit.close();
    },
  );

  test(
    'technology-specific role generation maps Angular, React, Node.js, and Full Stack accurately',
    () async {
      final masterRepo = _MasterCatalogRepo();
      final techCubit = CreateTeamCubit(
        getTeamOptionsUseCase: GetTeamOptionsUseCase(masterRepo),
        saveProjectUseCase: SaveProjectUseCase(masterRepo),
      );
      await techCubit.loadInitialOptions();

      final catalog = techCubit.formData.techCatalog;
      final frontendSpec = catalog.findSpecialization('frontend_web')!;
      final backendSpec = catalog.findSpecialization('backend_dev')!;
      final fullstackSpec = catalog.findSpecialization('fullstack_web')!;

      // Angular + frontend_web -> Angular Developer (no generic Frontend Developer)
      techCubit.toggleSpecialization(frontendSpec);
      techCubit.toggleStack('Angular');
      expect(
        techCubit.formData.roles.map((r) => r.title),
        contains('Angular Developer'),
      );
      expect(
        techCubit.formData.roles.any((r) => r.title == 'Frontend Developer'),
        isFalse,
      );

      // Add React -> Angular Developer + React Developer
      techCubit.toggleStack('React');
      expect(
        techCubit.formData.roles.map((r) => r.title),
        containsAll(['Angular Developer', 'React Developer']),
      );

      // Add Node.js + backend_dev -> Node.js Developer, Full Stack optional only
      techCubit.toggleSpecialization(backendSpec);
      techCubit.toggleStack('Node.js');
      expect(
        techCubit.formData.roles.map((r) => r.title),
        containsAll(['Angular Developer', 'React Developer', 'Node.js Developer']),
      );
      expect(
        techCubit.formData.roles.any((r) => r.title == 'Backend Developer'),
        isFalse,
      );
      expect(
        techCubit.formData.roles.any((r) => r.title == 'Full Stack Developer'),
        isFalse,
      );
      expect(
        techCubit.formData.availableSuggestions.any(
          (r) => r.templateId == 'role_fullstack_dev',
        ),
        isTrue,
      );

      // Remove Angular -> keeps React Developer and Node.js Developer
      techCubit.toggleStack('Angular');
      expect(
        techCubit.formData.roles.any((r) => r.title == 'Angular Developer'),
        isFalse,
      );
      expect(
        techCubit.formData.roles.map((r) => r.title),
        containsAll(['React Developer', 'Node.js Developer']),
      );

      // Explicit Full Stack selection & deselection
      techCubit.toggleSpecialization(fullstackSpec);
      expect(
        techCubit.formData.roles.any((r) => r.title == 'Full Stack Developer'),
        isTrue,
      );
      techCubit.toggleSpecialization(fullstackSpec);
      expect(
        techCubit.formData.roles.any((r) => r.title == 'Full Stack Developer'),
        isFalse,
      );

      await techCubit.close();
    },
  );

  test('renaming a generated role preserves its stable templateId across saves', () async {
    final masterRepo = _MasterCatalogRepo();
    final roleCubit = CreateTeamCubit(
      getTeamOptionsUseCase: GetTeamOptionsUseCase(masterRepo),
      saveProjectUseCase: SaveProjectUseCase(masterRepo),
    );
    await roleCubit.loadInitialOptions();

    final flutterSpec =
        roleCubit.formData.techCatalog.findSpecialization('flutter')!;
    roleCubit.toggleSpecialization(flutterSpec);
    final originalId = roleCubit.formData.roles.first.templateId;
    expect(originalId, 'role_flutter_dev');

    roleCubit.updateRoleDetails(index: 0, title: 'Lead Flutter Architect');
    expect(roleCubit.formData.roles.first.templateId, originalId);
    expect(roleCubit.formData.roles.first.identityKey, originalId);
    await roleCubit.close();
  });
}

class _MasterCatalogRepo implements CreateTeamRepositoryInterface {
  @override
  Future<TeamOptionsDataEntity> getTeamOptions() async {
    return const TeamOptionsDataEntity(
      domains: ['EdTech', 'FinTech'],
      techCategories: {},
      availableRoles: [],
      techCatalog: MasterTrackCatalog.catalog,
    );
  }

  @override
  Future<ProjectEntity> saveProject(
    ProjectEntity project, {
    String? localCoverImagePath,
    bool removeCoverImage = false,
    void Function(double progress)? onUploadProgress,
  }) async => project;
}
