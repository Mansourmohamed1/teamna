import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/core/shared/widgets/project_cover_image.dart';
import 'package:t2mna/features/home/domain/entities/home_summary_entity.dart';
import 'package:t2mna/features/home/presentation/widgets/home_workspace_card.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';

void main() {
  testWidgets('spotlight uses domain artwork when no cover is provided', (
    tester,
  ) async {
    final workspace = ProjectWorkspaceModel.fromMap({
      'id': 'project',
      'projectName': 'Ocean',
      'domainId': 'mobile',
    });
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, _) => MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: HomeWorkspaceCard(
                item: HomeContinueProject(
                  workspace: workspace,
                  userRoleLabel: 'Member',
                  isLeader: false,
                ),
                isPrimarySpotlight: true,
                onOpenWorkspace: () {},
              ),
            ),
          ),
        ),
      ),
    );
    final cover = tester.widget<ProjectCoverImage>(
      find.byType(ProjectCoverImage),
    );
    expect(cover.domain, 'mobile');
    expect(cover.imageUrl, isNull);
    expect(cover.projectTitle, 'Ocean');
    expect(tester.takeException(), isNull);
  });
}
