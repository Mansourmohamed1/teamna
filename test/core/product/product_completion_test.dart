import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/core/constants/app_links.dart';
import 'package:t2mna/core/services/deep_link_service.dart';
import 'package:t2mna/core/shared/widgets/copy_link_button.dart';
import 'package:t2mna/core/shared/widgets/profile_photo_preview.dart';
import 'package:t2mna/core/shared/widgets/teamna_image_viewer.dart';
import 'package:t2mna/core/shared/widgets/project_share_button.dart';
import 'package:t2mna/features/home/data/models/home_project_model.dart';
import 'package:t2mna/features/home/domain/entities/home_summary_entity.dart';

void main() {
  test('Home parses uploaded images and falls back to valid legacy fields', () {
    final project = HomeProjectModel.fromFirestore('p', {
      'projectName': 'Example',
      'coverImage': '',
      'projectImage': 'https://example.com/cover.png',
      'createdAt': Timestamp.fromDate(DateTime(2025, 1)),
    });
    expect(project.imageUrl, 'https://example.com/cover.png');
    expect(project.createdAt, DateTime(2025, 1));
    expect(
      HomeProjectModel.fromFirestore('q', {'imageUrl': 'invalid'}).imageUrl,
      isNull,
    );
  });

  test('Home selects unique eligible projects, with undated entries last', () {
    HomeProjectModel make(String id, String status, DateTime? date) =>
        HomeProjectModel.fromFirestore(id, {
          'projectName': id,
          'status': status,
          'totalOpenSeats': 2,
          if (date != null) 'createdAt': Timestamp.fromDate(date),
        });
    final selected = HomeSummaryEntity.selectFeaturedProjects(
      publishedProjects: [
        make('legacy', 'published', null),
        make('draft', 'draft', DateTime(2026)),
        make('new', 'published', DateTime(2025)),
        make('new', 'published', DateTime(2025)),
        make('old', 'published', DateTime(2024)),
      ],
      currentUserId: 'me',
      memberProjectIds: const {},
      appliedProjectIds: const {},
      userStack: const [],
      limit: 2,
    );
    expect(selected.map((p) => p.id), ['new', 'old']);
  });

  test('Project share text and route preserve the project destination', () {
    final url = AppLinks.projectUri('project123');
    expect(url.path, '/p/project123');
    expect(AppLinks.projectIdFrom(url), 'project123');
    final link = DeepLinkService.parse(url);
    expect(link, isA<ProjectDeepLink>());
    expect((link as ProjectDeepLink).projectId, 'project123');
    expect(DeepLinkService.parse(Uri.parse('/p')), isNull);
    expect(DeepLinkService.parse(Uri.parse('/p/id/extra')), isNull);
    final message = ProjectShareMessage.build(
      id: 'project123',
      name: 'Atlas',
      description: ' A   team ',
    );
    expect(message, contains('Atlas'));
    expect(message, contains('A team'));
    expect(message, contains(url.toString()));
  });

  testWidgets('Photo preview opens and closes from the avatar', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ProfilePhotoPreview(
            photoUrl: 'https://example.com/photo.png',
            child: Text('Avatar'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Avatar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.byType(TeamnaImageViewer), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(TeamnaImageViewer), findsNothing);
  });

  testWidgets('Copy button writes the URL and shows one message', (
    tester,
  ) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: CopyLinkButton(url: 'https://github.com/example')),
      ),
    );
    await tester.tap(find.byIcon(Icons.copy_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(copied, 'https://github.com/example');
    expect(find.text('Link copied'), findsOneWidget);
  });
}
