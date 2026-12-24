import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/profile/domain/entities/profile_project_entity.dart';
import 'package:t2mna/features/profile/domain/repositories/profile_repository.dart';
import 'package:t2mna/features/profile/domain/usecases/profile_usecases.dart';
import 'package:t2mna/features/profile/presentation/cubit/profile_projects_cubit.dart';
import 'package:t2mna/features/profile/presentation/widgets/profile_projects_section.dart';

class _ProfileRepository implements ProfileRepository {
  @override
  Future<ProfileProjectsData> getUserProjects({String? userId}) async {
    return const ProfileProjectsData(
      projects: [
        ProfileProjectEntity(
          id: 'p1',
          title: 'Leader project',
          description: '',
          domain: '',
          status: 'published',
          userRole: 'Leader',
          isOwner: true,
        ),
        ProfileProjectEntity(
          id: 'p2',
          title: 'Co-leader project',
          description: '',
          domain: '',
          status: 'active',
          userRole: 'Co-Leader',
        ),
        ProfileProjectEntity(
          id: 'p3',
          title: 'Member project',
          description: '',
          domain: '',
          status: 'active',
          userRole: 'Member',
        ),
      ],
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('shows leader, co-leader and member projects on the profile', (
    tester,
  ) async {
    final cubit = ProfileProjectsCubit(ProfileUseCases(_ProfileRepository()));
    await cubit.loadProjects(userId: 'member');
    addTearDown(cubit.close);
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, _) => MaterialApp(
          theme: AppTheme.light,
          home: BlocProvider.value(
            value: cubit,
            child: const Scaffold(
              body: SingleChildScrollView(child: ProfileProjectsSection()),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Leader project'), findsOneWidget);
    expect(find.text('Co-leader project'), findsOneWidget);
    expect(find.text('Member project'), findsOneWidget);
  });
}
