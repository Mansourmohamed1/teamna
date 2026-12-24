import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/presentation/screens/project_information_editor.dart';

void main() {
  final project = ProjectWorkspaceModel.fromMap({
    'id': 'p1',
    'projectName': 'Orbit',
    'problemStatement': 'A collaboration tool',
    'domainId': 'EdTech',
    'projectUrl': 'https://example.com',
  });

  Future<void> openEditor(
    WidgetTester tester,
    Future<bool> Function(Map<String, dynamic>) onSave,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, _) => MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ProjectInformationEditor(
                      project: project,
                      onSave: onSave,
                    ),
                  ),
                ),
                child: const Text('Open editor'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open editor'));
    await tester.pumpAndSettle();
    expect(find.byType(ProjectInformationEditor), findsOneWidget);
  }

  testWidgets('failed save retains input and retry sends only changed fields', (
    tester,
  ) async {
    final attempts = <Map<String, dynamic>>[];
    await openEditor(tester, (changes) async {
      attempts.add(changes);
      return attempts.length > 1;
    });
    await tester.enterText(find.byType(TextFormField).first, 'Orbit Studio');
    await tester.pump();
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(attempts, hasLength(1));
    expect(
      find.text('Could not save changes. Please try again.'),
      findsOneWidget,
    );
    expect(find.text('Orbit Studio'), findsOneWidget);
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(attempts, [
      {'projectName': 'Orbit Studio'},
      {'projectName': 'Orbit Studio'},
    ]);
    expect(find.text('Open editor'), findsOneWidget);
  });

  testWidgets('cancel protects edits and never saves', (tester) async {
    var saves = 0;
    await openEditor(tester, (_) async {
      saves++;
      return true;
    });
    await tester.enterText(find.byType(TextFormField).first, 'Changed');
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsOneWidget);
    await tester.tap(find.text('Keep editing'));
    await tester.pumpAndSettle();
    expect(find.text('Changed'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.text('Open editor'), findsOneWidget);
    expect(saves, 0);
  });
}
