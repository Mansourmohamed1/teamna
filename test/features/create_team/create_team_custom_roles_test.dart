import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/features/create_team/data/models/team_role_model.dart';
import 'package:t2mna/features/create_team/domain/entities/project_entity.dart';
import 'package:t2mna/features/create_team/domain/entities/team_option_data_entity.dart';
import 'package:t2mna/features/create_team/domain/entities/team_role_entity.dart';
import 'package:t2mna/features/create_team/domain/repositories/create_team_repository.dart';
import 'package:t2mna/features/create_team/domain/usecases/get_team_options_usecase.dart';
import 'package:t2mna/features/create_team/domain/usecases/save_project_usecase.dart';
import 'package:t2mna/features/create_team/presentation/cubit/create_team_cubit.dart';
import 'package:t2mna/features/create_team/presentation/cubit/create_team_state.dart';
import 'package:t2mna/features/home/data/models/home_project_model.dart';

class _FakeCreateTeamRepository implements CreateTeamRepositoryInterface {
  ProjectEntity? lastSavedProject;

  @override
  Future<TeamOptionsDataEntity> getTeamOptions() async {
    return const TeamOptionsDataEntity(
      domains: ['EdTech'],
      techCategories: {},
      availableRoles: [
        TeamRoleEntity(
          title: 'Flutter Developer',
          subtitle: 'Flutter · BLoC · Dart',
          category: 'mobile',
        ),
      ],
    );
  }

  @override
  Future<ProjectEntity> saveProject(
    ProjectEntity project, {
    String? localCoverImagePath,
    bool removeCoverImage = false,
    void Function(double progress)? onUploadProgress,
  }) async {
    lastSavedProject = project;
    return project;
  }
}

void main() {
  group('CreateTeamCubit custom roles', () {
    late _FakeCreateTeamRepository repository;
    late CreateTeamCubit cubit;

    setUp(() async {
      repository = _FakeCreateTeamRepository();
      cubit = CreateTeamCubit(
        getTeamOptionsUseCase: GetTeamOptionsUseCase(repository),
        saveProjectUseCase: SaveProjectUseCase(repository),
      );
      await cubit.loadInitialOptions();
    });

    tearDown(() async {
      await cubit.close();
    });

    test('rejects empty names and case-insensitive duplicates', () {
      expect(cubit.addCustomRole('   '), isNotNull);
      expect(cubit.addCustomRole('Flutter Developer'), isNotNull);
      expect(cubit.addCustomRole(' Front-End Developer '), isNull);
      expect(cubit.addCustomRole('front-end developer'), isNotNull);
      expect(cubit.formData.roles.last.title, 'Front-End Developer');
    });

    test(
      'updates custom and predefined seat counts without going negative',
      () {
        expect(cubit.addCustomRole('AI Engineer'), isNull);
        final customRoleIndex = cubit.formData.roles.length - 1;

        cubit.incrementRole(0);
        cubit.incrementRole(customRoleIndex);
        cubit.incrementRole(customRoleIndex);
        cubit.decrementRole(customRoleIndex);

        expect(cubit.formData.totalSeats(), 2);
        expect(cubit.formData.roles[customRoleIndex].count, 1);
        cubit.decrementRole(customRoleIndex);
        cubit.decrementRole(customRoleIndex);
        expect(cubit.formData.roles[customRoleIndex].count, 0);
        expect(cubit.formData.totalSeats(), 1);
      },
    );

    test('removes custom roles but never removes predefined roles', () {
      expect(cubit.addCustomRole('Data Analyst'), isNull);
      cubit.removeCustomRole(0);
      expect(cubit.formData.roles.first.title, 'Flutter Developer');

      cubit.removeCustomRole(1);
      expect(cubit.formData.roles, hasLength(1));
      expect(cubit.formData.roles.single.title, 'Flutter Developer');
    });

    test('restores custom roles and zero seats from a saved draft', () async {
      final draft = HomeProjectModel.fromFirestore('draft_1', {
        'projectName': 'Draft project',
        'status': 'draft',
        'totalOpenSeats': 3,
        'requiredRoles': {
          'front_end_developer': {
            'title': 'Front-End Developer',
            'subtitle': 'Custom role',
            'category': 'custom',
            'totalSeats': 3,
            'filledSeats': 0,
          },
          'ai_engineer': {
            'title': 'AI Engineer',
            'subtitle': 'Custom role',
            'category': 'custom',
            'totalSeats': 0,
            'filledSeats': 0,
          },
        },
      }).toCreateProjectEntity();

      cubit.loadDraft(draft);
      await cubit.loadInitialOptions();

      final frontEndRole = cubit.formData.roles.singleWhere(
        (role) => role.title == 'Front-End Developer',
      );
      final aiRole = cubit.formData.roles.singleWhere(
        (role) => role.title == 'AI Engineer',
      );
      expect(frontEndRole.count, 3);
      expect(aiRole.count, 0);
      expect(
        cubit.formData.formattedOpenSeats(),
        contains('Front-End Developer: 3 · AI Engineer: 0'),
      );

      await cubit.submitProject(isDraft: true);
      expect(cubit.state, isA<CreateTeamSuccess>());
      expect(
        repository.lastSavedProject!.roles.map((role) => role.title),
        containsAll(['Front-End Developer', 'AI Engineer']),
      );
    });

    test(
      'serializes a zero-seat custom role with the existing role fields',
      () {
        final role = TeamRoleModel.fromEntity(
          const TeamRoleEntity(
            title: 'Machine Learning Engineer',
            subtitle: 'Custom role',
            category: 'custom',
          ),
        );

        expect(role.toMap(), {
          'title': 'Machine Learning Engineer',
          'subtitle': 'Custom role',
          'category': 'custom',
          'totalSeats': 0,
          'filledSeats': 0,
        });
      },
    );
  });
}
