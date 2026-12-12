import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/core/constants/app_assets.dart';
import 'package:t2mna/core/shared/project_image_resolver.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/presentation/pages/workspace_card.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/workspace_shell_header.dart';

void main() {
  ProjectWorkspaceModel makeProject({
    String? coverImageUrl,
    String domainId = 'edtech',
  }) {
    return ProjectWorkspaceModel(
      id: 'p1',
      projectName: 'T2MNA Study Hub',
      projectUrl: 't2mna.app/p/study-hub',
      problemStatement: 'Helping students collaborate on graduation projects.',
      domainId: domainId,
      status: 'open',
      coverImageUrl: coverImageUrl,
      createdByUserId: 'u1',
      techStack: const ['Flutter', 'Firebase'],
      totalOpenSeats: 3,
      commitment: const ProjectCommitmentModel(
        durationType: 'weeks',
        durationWeeks: 8,
        requireExitHandoff: true,
        term: 'Spring',
        weeklyHours: 10,
      ),
      members: {
        'u1': const ProjectMemberModel(
          userId: 'u1',
          role: 'leader',
          leadershipRole: 'leader',
        ),
      },
      requiredRoles: const {},
    );
  }

  group('ProjectWorkspaceModel image parsing', () {
    test('parses canonical coverImage and preserves all fields', () {
      final model = ProjectWorkspaceModel.fromMap({
        'id': 'p1',
        'projectName': 'Campus App',
        'domainId': 'edtech',
        'status': 'open',
        'coverImage': 'https://res.cloudinary.com/iqlawknc/image/upload/v1/c.png',
        'createdByUserId': 'u1',
      });

      expect(
        model.coverImageUrl,
        'https://res.cloudinary.com/iqlawknc/image/upload/v1/c.png',
      );
      expect(model.projectName, 'Campus App');
      expect(model.toMap()['coverImage'], model.coverImageUrl);
    });

    test('falls back to legacy projectImage and imageUrl', () {
      final fromProjectImage = ProjectWorkspaceModel.fromMap({
        'id': 'p2',
        'projectImage': 'https://example.com/legacy1.png',
      });
      final fromImageUrl = ProjectWorkspaceModel.fromMap({
        'id': 'p3',
        'imageUrl': 'https://example.com/legacy2.png',
      });

      expect(fromProjectImage.coverImageUrl, 'https://example.com/legacy1.png');
      expect(fromImageUrl.coverImageUrl, 'https://example.com/legacy2.png');
    });

    test('sanitizes missing, empty, or malformed URLs to null', () {
      final missing = ProjectWorkspaceModel.fromMap({'id': 'p4'});
      final empty = ProjectWorkspaceModel.fromMap({
        'id': 'p5',
        'coverImage': '   ',
      });
      final invalid = ProjectWorkspaceModel.fromMap({
        'id': 'p6',
        'coverImage': 'not-a-url',
      });

      expect(missing.coverImageUrl, isNull);
      expect(empty.coverImageUrl, isNull);
      expect(invalid.coverImageUrl, isNull);
    });
  });

  group('ProjectImageResolver domain coverage', () {
    test('resolves all known domains and falls back for unknown/missing', () {
      expect(
        ProjectImageResolver.resolve(domain: 'EdTech').domainAssetPath,
        AppAssets.projectDomainEdtech,
      );
      expect(
        ProjectImageResolver.resolve(domain: 'Health').domainAssetPath,
        AppAssets.projectDomainHealth,
      );
      expect(
        ProjectImageResolver.resolve(domain: 'FinTech').domainAssetPath,
        AppAssets.projectDomainFintech,
      );
      expect(
        ProjectImageResolver.resolve(domain: 'Transport').domainAssetPath,
        AppAssets.projectDomainTransport,
      );
      expect(
        ProjectImageResolver.resolve(domain: 'E-commerce').domainAssetPath,
        AppAssets.projectDomainEcommerce,
      );
      expect(
        ProjectImageResolver.resolve(domain: 'Social').domainAssetPath,
        AppAssets.projectDomainSocial,
      );
      expect(
        ProjectImageResolver.resolve(domain: 'CustomDomain').domainAssetPath,
        AppAssets.projectDomainDefault,
      );
      expect(
        ProjectImageResolver.resolve(domain: null).domainAssetPath,
        AppAssets.projectDomainDefault,
      );
    });
  });

  group('Workspace UI integration', () {
    testWidgets('WorkspaceShellHeader renders cover, role, and callbacks', (
      tester,
    ) async {
      var backTapped = false;
      var settingsTapped = false;

      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(375, 812),
          builder: (_, _) => MaterialApp(
            home: Scaffold(
              body: WorkspaceShellHeader(
                project: makeProject(domainId: 'fintech'),
                roleLabel: 'Leader',
                isLeaderRole: true,
                onBackTap: () => backTapped = true,
                onSettingsTap: () => settingsTapped = true,
              ),
            ),
          ),
        ),
      );

      expect(find.text('T2MNA Study Hub'), findsOneWidget);
      expect(find.text('Leader'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.tap(find.byIcon(Icons.settings_outlined));
      expect(backTapped, isTrue);
      expect(settingsTapped, isTrue);
    });

    testWidgets('WorkspaceCard renders on small screen without overflow', (
      tester,
    ) async {
      var tapped = false;
      var moreTapped = false;

      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(320, 640),
          builder: (_, _) => MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: WorkspaceCard(
                  project: makeProject(domainId: 'health'),
                  currentUserId: 'u1',
                  onTap: () => tapped = true,
                  onMorePressed: () => moreTapped = true,
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('T2MNA Study Hub'), findsOneWidget);
      await tester.tap(find.text('T2MNA Study Hub'));
      expect(tapped, isTrue);

      await tester.tap(find.text('Tasks'));
      expect(moreTapped, isTrue);
    });
  });
}
